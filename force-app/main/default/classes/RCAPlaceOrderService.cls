/**
 * Service class for calling RCA PlaceOrder API via HTTP
 * Based on: https://github.com/bgaldino/rlm-base-dev/tree/main/postman
 *
 * This properly creates orders with:
 * - Order + OrderAction + AppUsageAssignment + OrderItems in one transaction
 * - Enables proper RCA assetization and billing
 */
public class RCAPlaceOrderService {

    private static final String API_VERSION = 'v66.0';

    /**
     * Place an order using RCA Commerce API
     * This runs asynchronously via @future to allow HTTP callouts
     */
    @future(callout=true)
    public static void placeOrderAsync(String orderRequestJson) {
        try {
            OrderRequest request = (OrderRequest) JSON.deserialize(orderRequestJson, OrderRequest.class);

            // Call the synchronous version
            PlaceOrderResult result = placeOrderSync(
                request.accountId,
                request.contactId,
                request.pricebookId,
                request.productItems,
                request.effectiveDate
            );

            if (!result.success) {
                System.debug('❌ PlaceOrder failed: ' + result.errorMessage);
                // Could log to a custom object or send notification
            } else {
                System.debug('✅ PlaceOrder succeeded: Order ID = ' + result.orderId);
            }

        } catch (Exception e) {
            System.debug('❌ Error in placeOrderAsync: ' + e.getMessage());
            System.debug('Stack: ' + e.getStackTraceString());
        }
    }

    /**
     * Synchronous version of placeOrder for testing and synchronous contexts
     */
    public static PlaceOrderResult placeOrderSync(
        Id accountId,
        Id contactId,
        Id pricebookId,
        List<OrderItemRequest> productItems,
        Date effectiveDate
    ) {
        PlaceOrderResult result = new PlaceOrderResult();

        try {
            // Query ProductSellingModels via PricebookEntry
            Set<Id> pbeIds = new Set<Id>();
            for (OrderItemRequest item : productItems) {
                pbeIds.add(item.pricebookEntryId);
            }

            Map<Id, PricebookEntry> pbeMap = new Map<Id, PricebookEntry>([
                SELECT Id, Product2Id, ProductSellingModelId, ProductSellingModel.Name, ProductSellingModel.PricingTermUnit
                FROM PricebookEntry
                WHERE Id IN :pbeIds
            ]);

            // Build the composite graph request
            Map<String, Object> requestBody = buildPlaceOrderRequest(
                accountId,
                pricebookId,
                productItems,
                pbeMap,
                effectiveDate
            );

            // Make the HTTP callout
            HttpResponse response = callPlaceOrderAPI(requestBody);

            // Parse response
            if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                System.debug('Response Map: ' + JSON.serializePretty(responseMap));

                // Check if API returned success=false (graph validation error)
                Boolean apiSuccess = responseMap.containsKey('success') ?
                    (Boolean) responseMap.get('success') : true;

                if (!apiSuccess) {
                    // API returned 20x but with success=false and errors
                    result.success = false;
                    result.statusCode = response.getStatusCode();

                    // Extract error messages
                    List<Object> errors = (List<Object>) responseMap.get('errors');
                    if (errors != null && !errors.isEmpty()) {
                        List<String> errorMessages = new List<String>();
                        for (Object err : errors) {
                            Map<String, Object> errorMap = (Map<String, Object>) err;
                            String msg = (String) errorMap.get('message');
                            if (msg != null) {
                                errorMessages.add(msg);
                            }
                        }
                        result.errorMessage = String.join(errorMessages, '; ');
                    } else {
                        result.errorMessage = 'API validation failed';
                    }
                    System.debug('❌ PlaceOrder validation failed: ' + result.errorMessage);
                } else {
                    // Success! Extract order ID
                    String orderId = extractOrderIdFromResponse(responseMap);

                    result.success = true;
                    result.orderId = orderId;
                    result.statusCode = response.getStatusCode();
                    System.debug('✅ PlaceOrder API Success: Order ' + orderId);
                }

            } else {
                result.success = false;
                result.statusCode = response.getStatusCode();
                result.errorMessage = 'API Error: ' + response.getStatus() + ' - ' + response.getBody();
                System.debug('❌ PlaceOrder API Failed: ' + result.errorMessage);
            }

        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            System.debug('❌ Exception in placeOrderSync: ' + e.getMessage());
        }

        return result;
    }

    /**
     * Build the PlaceOrder API request body following RCA pattern
     */
    private static Map<String, Object> buildPlaceOrderRequest(
        Id accountId,
        Id pricebookId,
        List<OrderItemRequest> productItems,
        Map<Id, PricebookEntry> pbeMap,
        Date effectiveDate
    ) {
        // Build composite graph records
        List<Map<String, Object>> graphRecords = new List<Map<String, Object>>();

        // Record 1: Order
        Map<String, Object> orderRecord = new Map<String, Object>{
            'referenceId' => 'refOrder',
            'record' => new Map<String, Object>{
                'attributes' => new Map<String, String>{
                    'type' => 'Order',
                    'method' => 'POST'
                },
                'AccountId' => accountId,
                'EffectiveDate' => effectiveDate.format(),
                'Pricebook2Id' => pricebookId,
                'Status' => 'Draft',
                'Type' => 'New'
            }
        };
        graphRecords.add(orderRecord);

        // Record 2: OrderAction (Type=Add for new products)
        Map<String, Object> orderActionRecord = new Map<String, Object>{
            'referenceId' => 'refOrderAction',
            'record' => new Map<String, Object>{
                'attributes' => new Map<String, String>{
                    'type' => 'OrderAction',
                    'method' => 'POST'
                },
                'OrderId' => '@{refOrder.id}',
                'Type' => 'Add'
            }
        };
        graphRecords.add(orderActionRecord);

        // Record 3: AppUsageAssignment (CRITICAL for RCA assetization)
        Map<String, Object> appUsageRecord = new Map<String, Object>{
            'referenceId' => 'refAppUsageAssign',
            'record' => new Map<String, Object>{
                'attributes' => new Map<String, String>{
                    'type' => 'AppUsageAssignment',
                    'method' => 'POST'
                },
                'RecordId' => '@{refOrder.id}',
                'AppUsageType' => 'RevenueLifecycleManagement'
            }
        };
        graphRecords.add(appUsageRecord);

        // Records 4+: OrderItems
        Integer itemCounter = 1;
        for (OrderItemRequest item : productItems) {
            Map<String, Object> itemRecord = new Map<String, Object>{
                'attributes' => new Map<String, String>{
                    'type' => 'OrderItem',
                    'method' => 'POST'
                },
                'OrderId' => '@{refOrder.id}',
                'OrderActionId' => '@{refOrderAction.id}',
                'Product2Id' => item.productId,
                'PricebookEntryId' => item.pricebookEntryId,
                'Quantity' => item.quantity,
                'UnitPrice' => item.unitPrice,
                'ListPrice' => item.listPrice
            };

            // Check ProductSellingModel to determine which fields to set
            PricebookEntry pbe = pbeMap.get(item.pricebookEntryId);
            if (pbe != null && pbe.ProductSellingModel != null) {
                String psmName = pbe.ProductSellingModel.Name;
                String pricingTermUnit = pbe.ProductSellingModel.PricingTermUnit;

                System.debug('Product: ' + item.productId + ', PSM: ' + psmName + ', PricingTermUnit: ' + pricingTermUnit);

                // Set subscription fields for Evergreen products
                // NOTE: Do NOT set EndDate for Evergreen products - they run indefinitely
                if (psmName == 'Evergreen Monthly' || pricingTermUnit == 'Month') {
                    itemRecord.put('ServiceDate', item.serviceDate.format());
                    itemRecord.put('PeriodBoundary', 'Anniversary');
                    itemRecord.put('BillingFrequency2', 'Monthly');
                    System.debug('  → Setting subscription fields (Evergreen Monthly)');
                }
                // For "One-Time" PSM, don't set BillingFrequency2/PeriodBoundary
                else if (psmName == 'One-Time') {
                    // Just set ServiceDate if provided (order item start date)
                    if (item.serviceDate != null) {
                        itemRecord.put('ServiceDate', item.serviceDate.format());
                    }
                    System.debug('  → One-Time product, no billing frequency');
                }
            }

            Map<String, Object> orderItemRecord = new Map<String, Object>{
                'referenceId' => 'refOrderItem' + itemCounter++,
                'record' => itemRecord
            };
            graphRecords.add(orderItemRecord);
        }

        // Build complete request body
        Map<String, Object> requestBody = new Map<String, Object>{
            'pricingPref' => 'System',
            'configurationInput' => 'RunAndAllowErrors',
            'configurationOptions' => new Map<String, Object>{
                'validateProductCatalog' => true,
                'validateAmendRenewCancel' => true,
                'executeConfigurationRules' => true,
                'addDefaultConfiguration' => true
            },
            'graph' => new Map<String, Object>{
                'graphId' => 'equinoxOrderGraph',
                'records' => graphRecords
            }
        };

        return requestBody;
    }

    /**
     * Make HTTP callout to PlaceOrder API using Named Credential
     */
    private static HttpResponse callPlaceOrderAPI(Map<String, Object> requestBody) {
        // Use Named Credential for authentication
        String endpoint = 'callout:Salesforce_Same_Org/services/data/' + API_VERSION + '/commerce/sales-orders/actions/place';

        // Build HTTP request
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        // Authorization header is automatically added by Named Credential

        req.setBody(JSON.serialize(requestBody));
        req.setTimeout(120000); // 2 minutes

        System.debug('PlaceOrder API Request:');
        System.debug('  Endpoint: ' + endpoint);
        System.debug('  Body: ' + JSON.serializePretty(requestBody));

        // Make callout
        Http http = new Http();
        HttpResponse response = http.send(req);

        System.debug('PlaceOrder API Response:');
        System.debug('  Status: ' + response.getStatusCode() + ' ' + response.getStatus());
        System.debug('  Body: ' + response.getBody());

        return response;
    }

    /**
     * Extract Order ID from PlaceOrder API response
     */
    private static String extractOrderIdFromResponse(Map<String, Object> responseMap) {
        try {
            // First check: Direct orderId field (PlaceOrder API returns this)
            if (responseMap.containsKey('orderId')) {
                return (String) responseMap.get('orderId');
            }

            // Second check: Graph structure { "graph": { "graphResponse": [...] } }
            Map<String, Object> graph = (Map<String, Object>) responseMap.get('graph');
            if (graph != null) {
                List<Object> graphResponse = (List<Object>) graph.get('graphResponse');
                if (graphResponse != null && !graphResponse.isEmpty()) {
                    // Find the Order record in the response (referenceId: refOrder)
                    for (Object record : graphResponse) {
                        Map<String, Object> recordMap = (Map<String, Object>) record;
                        if (recordMap.get('referenceId') == 'refOrder') {
                            Map<String, Object> body = (Map<String, Object>) recordMap.get('body');
                            if (body != null) {
                                return (String) body.get('id');
                            }
                        }
                    }
                }
            }

            // Fallback: try to find any Order ID in first graph response
            if (graph != null && graph.containsKey('graphResponse')) {
                List<Object> graphResponse = (List<Object>) graph.get('graphResponse');
                if (graphResponse != null && !graphResponse.isEmpty()) {
                    Map<String, Object> firstRecord = (Map<String, Object>) graphResponse[0];
                    Map<String, Object> body = (Map<String, Object>) firstRecord.get('body');
                    if (body != null && body.containsKey('id')) {
                        return (String) body.get('id');
                    }
                }
            }

        } catch (Exception e) {
            System.debug('Error extracting Order ID: ' + e.getMessage());
        }

        return null;
    }

    /**
     * Get a valid session ID for REST API calls
     * Lightning/Aura sessions don't work for REST, so we use a VF page workaround
     */
    private static String getValidSessionId() {
        // Try to get a valid session ID from a Visualforce page
        // This workaround provides a backend session ID that works with REST API
        try {
            PageReference sessionPage = Page.SessionIdProvider;
            String sessionId = sessionPage.getContent().toString().trim();
            System.debug('Got valid session ID from VF page, length: ' + sessionId.length());
            return sessionId;
        } catch (Exception e) {
            System.debug('Could not get session from VF page: ' + e.getMessage());
            // Fall back to UserInfo session ID (won't work in Lightning but better than nothing)
            return UserInfo.getSessionId();
        }
    }

    // ==================== WRAPPER CLASSES ====================

    public class OrderRequest {
        public Id accountId;
        public Id contactId;
        public Id pricebookId;
        public Date effectiveDate;
        public List<OrderItemRequest> productItems;
    }

    public class OrderItemRequest {
        public Id productId;
        public Id pricebookEntryId;
        public Decimal quantity;
        public Decimal unitPrice;
        public Decimal listPrice;
        public Date serviceDate;  // Start date for subscription
        public Date endDate;      // End date for subscription (optional)
    }

    public class PlaceOrderResult {
        public Boolean success;
        public String orderId;
        public Integer statusCode;
        public String errorMessage;
    }

}
