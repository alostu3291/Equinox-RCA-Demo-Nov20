/**
 * Service class for calling RCA PlaceTransaction API via HTTP
 * Use this to add products to an EXISTING order (created via DML)
 *
 * PlaceTransaction vs PlaceOrder:
 * - PlaceTransaction: Adds products to existing Order
 * - PlaceOrder: Creates new Order + products in one transaction
 */
public class RCAPlaceTransactionService {

    private static final String API_VERSION = 'v66.0';

    /**
     * Add products to existing order using PlaceTransaction API
     *
     * @param orderId - Existing Order ID (created via DML)
     * @param productItems - Products to add
     * @return PlaceTransactionResult with success/failure info
     */
    public static PlaceTransactionResult placeTransactionSync(
        Id orderId,
        List<OrderItemRequest> productItems
    ) {
        PlaceTransactionResult result = new PlaceTransactionResult();

        try {
            // Verify order exists
            Order existingOrder = [
                SELECT Id, AccountId, Pricebook2Id, EffectiveDate, Status,
                       (SELECT Id FROM AppUsageAssignments WHERE AppUsageType = 'RevenueLifecycleManagement')
                FROM Order
                WHERE Id = :orderId
                LIMIT 1
            ];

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
            Map<String, Object> requestBody = buildPlaceTransactionRequest(
                existingOrder,
                productItems,
                pbeMap
            );

            // Make the HTTP callout
            HttpResponse response = callPlaceTransactionAPI(requestBody);

            // Parse response
            if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                System.debug('Response Map: ' + JSON.serializePretty(responseMap));

                Boolean apiSuccess = responseMap.containsKey('success') ?
                    (Boolean) responseMap.get('success') : true;

                if (!apiSuccess) {
                    result.success = false;
                    result.statusCode = response.getStatusCode();
                    result.errorMessage = extractErrors(responseMap);
                    System.debug('❌ PlaceTransaction validation failed: ' + result.errorMessage);
                } else {
                    result.success = true;
                    result.orderId = orderId;
                    result.statusCode = response.getStatusCode();
                    System.debug('✅ PlaceTransaction API Success: Order ' + orderId);
                }

            } else {
                result.success = false;
                result.statusCode = response.getStatusCode();
                result.errorMessage = 'API Error: ' + response.getStatus() + ' - ' + response.getBody();
                System.debug('❌ PlaceTransaction API Failed: ' + result.errorMessage);
            }

        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            System.debug('❌ Exception in placeTransactionSync: ' + e.getMessage());
        }

        return result;
    }

    /**
     * Build PlaceTransaction API request
     * Key difference: Order already exists, only create OrderAction + OrderItems
     */
    private static Map<String, Object> buildPlaceTransactionRequest(
        Order existingOrder,
        List<OrderItemRequest> productItems,
        Map<Id, PricebookEntry> pbeMap
    ) {
        List<Map<String, Object>> graphRecords = new List<Map<String, Object>>();

        // Record 1: OrderAction (Type=Add for new products)
        Map<String, Object> orderActionRecord = new Map<String, Object>{
            'referenceId' => 'refOrderAction',
            'record' => new Map<String, Object>{
                'attributes' => new Map<String, String>{
                    'type' => 'OrderAction',
                    'method' => 'POST'
                },
                'OrderId' => existingOrder.Id,  // Real Order ID, not @{refOrder.id}
                'Type' => 'Add'
            }
        };
        graphRecords.add(orderActionRecord);

        // Record 2: AppUsageAssignment (only if Order doesn't have one)
        Boolean hasAppUsage = !existingOrder.AppUsageAssignments.isEmpty();
        if (!hasAppUsage) {
            Map<String, Object> appUsageRecord = new Map<String, Object>{
                'referenceId' => 'refAppUsageAssign',
                'record' => new Map<String, Object>{
                    'attributes' => new Map<String, String>{
                        'type' => 'AppUsageAssignment',
                        'method' => 'POST'
                    },
                    'RecordId' => existingOrder.Id,  // Real Order ID
                    'AppUsageType' => 'RevenueLifecycleManagement'
                }
            };
            graphRecords.add(appUsageRecord);
        }

        // Records 3+: OrderItems
        Integer itemCounter = 1;
        for (OrderItemRequest item : productItems) {
            Map<String, Object> itemRecord = new Map<String, Object>{
                'attributes' => new Map<String, String>{
                    'type' => 'OrderItem',
                    'method' => 'POST'
                },
                'OrderId' => existingOrder.Id,  // Real Order ID
                'OrderActionId' => '@{refOrderAction.id}',  // Reference to OrderAction created above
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
                'graphId' => 'equinoxTransactionGraph',
                'records' => graphRecords
            }
        };

        return requestBody;
    }

    /**
     * Make HTTP callout to PlaceTransaction API
     */
    private static HttpResponse callPlaceTransactionAPI(Map<String, Object> requestBody) {
        // Different endpoint: place-transaction instead of place
        String endpoint = 'callout:Salesforce_Same_Org/services/data/' + API_VERSION +
                         '/commerce/sales-orders/actions/place-transaction';

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(requestBody));
        req.setTimeout(120000);

        System.debug('PlaceTransaction API Request:');
        System.debug('  Endpoint: ' + endpoint);
        System.debug('  Body: ' + JSON.serializePretty(requestBody));

        Http http = new Http();
        HttpResponse response = http.send(req);

        System.debug('PlaceTransaction API Response:');
        System.debug('  Status: ' + response.getStatusCode() + ' ' + response.getStatus());
        System.debug('  Body: ' + response.getBody());

        return response;
    }

    /**
     * Extract error messages from API response
     */
    private static String extractErrors(Map<String, Object> responseMap) {
        List<Object> errors = (List<Object>) responseMap.get('errors');
        if (errors != null && !errors.isEmpty()) {
            List<String> errorMessages = new List<String>();
            for (Object err : errors) {
                Map<String, Object> errorMap = (Map<String, Object>) err;
                String msg = (String) errorMap.get('message');
                if (msg != null) errorMessages.add(msg);
            }
            return String.join(errorMessages, '; ');
        }
        return 'API validation failed';
    }

    // ==================== WRAPPER CLASSES ====================

    public class OrderItemRequest {
        public Id productId;
        public Id pricebookEntryId;
        public Decimal quantity;
        public Decimal unitPrice;
        public Decimal listPrice;
        public Date serviceDate;  // Start date for subscription
    }

    public class PlaceTransactionResult {
        public Boolean success;
        public String orderId;
        public Integer statusCode;
        public String errorMessage;
    }

}
