/**
 * Flow action wrapper for CommerceOrders.PlaceOrderExecutor
 * Allows Flow to call RCA Place Order API
 */
public class PlaceSalesTransactionFlowAction {

    /**
     * Get available products for the Order's pricebook (for LWC product selector)
     * @param orderId - The Order ID
     * @return List of ProductInfo with details for display
     */
    @AuraEnabled(cacheable=true)
    public static List<ProductInfo> getAvailableProducts(String orderId) {
        try {
            // Get Order's Pricebook
            Order ord = [SELECT Id, Pricebook2Id FROM Order WHERE Id = :orderId LIMIT 1];

            // Get available PricebookEntries
            List<PricebookEntry> pbes = [
                SELECT Id, Product2Id, Product2.Name, UnitPrice, ProductSellingModelId,
                       ProductSellingModel.SellingModelType
                FROM PricebookEntry
                WHERE Pricebook2Id = :ord.Pricebook2Id
                AND IsActive = true
                AND ProductSellingModelId != null
                ORDER BY Product2.Name
            ];

            // Convert to simple wrapper for LWC
            List<ProductInfo> products = new List<ProductInfo>();
            for (PricebookEntry pbe : pbes) {
                ProductInfo info = new ProductInfo();
                info.id = pbe.Id;
                info.productName = pbe.Product2.Name;
                info.unitPrice = pbe.UnitPrice;
                info.sellingModelType = pbe.ProductSellingModel?.SellingModelType;
                products.add(info);
            }

            return products;

        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * LWC-callable method to add products to an Order
     * @param orderId - The Order ID to add products to
     * @param pricebookEntryIds - List of PricebookEntry IDs selected by user
     * @return Result with success flag and any error messages
     */
    @AuraEnabled
    public static Result addProductsToOrder(String orderId, List<String> pricebookEntryIds) {
        try {
            // Query Order
            Order ord = [SELECT Id FROM Order WHERE Id = :orderId LIMIT 1];

            // Query PricebookEntries to get all needed fields
            List<PricebookEntry> pbes = [
                SELECT Id, Product2Id, UnitPrice
                FROM PricebookEntry
                WHERE Id IN :pricebookEntryIds
            ];

            // Build OrderItems with quantity = 1
            List<OrderItem> orderItems = new List<OrderItem>();
            for (PricebookEntry pbe : pbes) {
                orderItems.add(new OrderItem(
                    OrderId = orderId,
                    Product2Id = pbe.Product2Id,
                    PricebookEntryId = pbe.Id,
                    Quantity = 1,
                    UnitPrice = pbe.UnitPrice,
                    ListPrice = pbe.UnitPrice,
                    ServiceDate = Date.today()
                ));
            }

            // Call the main processing method
            Request req = new Request();
            req.orderRecord = ord;
            req.orderActionRecord = new OrderAction(OrderId = orderId, Type = 'Add');
            req.orderItems = orderItems;

            List<Result> results = placeSalesTransaction(new List<Request>{ req });
            return results[0];

        } catch (Exception e) {
            Result result = new Result();
            result.success = false;
            result.errorMessage = e.getMessage();
            return result;
        }
    }

    @InvocableMethod(
        label='Place Sales Transaction (RCA)'
        description='Calls RCA Place Order API with Order and OrderItems'
        category='Revenue Cloud'
    )
    public static List<Result> placeSalesTransaction(List<Request> requests) {
        List<Result> results = new List<Result>();

        for (Request req : requests) {
            Result result = new Result();

            try {
                System.debug('========== INPUT DEBUG ==========');
                System.debug('Order ID: ' + req.orderRecord.Id);
                System.debug('OrderItems count: ' + req.orderItems.size());
                for (OrderItem oi : req.orderItems) {
                    System.debug('  - Product2Id: ' + oi.Product2Id + ', PricebookEntryId: ' + oi.PricebookEntryId);
                }
                System.debug('=================================');

                // Query Order with all fields RCA might need
                Order fullOrder = [
                    SELECT Id, AccountId, Pricebook2Id, EffectiveDate, Status, Type
                    FROM Order
                    WHERE Id = :req.orderRecord.Id
                    LIMIT 1
                ];

                // Build records list using CommerceOrders namespace
                // Match the Quote example: include Order with PATCH method
                List<CommerceOrders.RecordWithReferenceRequest> records = new List<CommerceOrders.RecordWithReferenceRequest>();

                // Add Order with PATCH method (like Quote in the example)
                CommerceOrders.RecordResource orderResource = new CommerceOrders.RecordResource(
                    Schema.Order.SObjectType,
                    'PATCH',
                    fullOrder.Id
                );
                records.add(new CommerceOrders.RecordWithReferenceRequest('refOrder', orderResource));

                // Add OrderAction (reference Order via graph like QuoteLineItem does)
                CommerceOrders.RecordResource actionResource = new CommerceOrders.RecordResource(
                    Schema.OrderAction.SObjectType,
                    'POST'
                );
                actionResource.fieldValues = new Map<String, Object>{
                    'OrderId' => '@{refOrder.id}',  // Graph reference like QuoteLineItem example
                    'Type' => 'Add'
                };
                records.add(new CommerceOrders.RecordWithReferenceRequest('refOrderAction', actionResource));

                // Add AppUsageAssignment (REQUIRED for RCA assetization)
                CommerceOrders.RecordResource appUsageResource = new CommerceOrders.RecordResource(
                    Schema.AppUsageAssignment.SObjectType,
                    'POST'
                );
                appUsageResource.fieldValues = new Map<String, Object>{
                    'RecordId' => '@{refOrder.id}',  // Graph reference to Order
                    'AppUsageType' => 'RevenueLifecycleManagement'
                };
                records.add(new CommerceOrders.RecordWithReferenceRequest('refAppUsageAssign', appUsageResource));

                // Add OrderItems
                Integer itemNum = 1;
                for (OrderItem oi : req.orderItems) {
                    // Query ProductSellingModel to determine if subscription fields needed
                    PricebookEntry pbe = [
                        SELECT Id, ProductSellingModelId, ProductSellingModel.SellingModelType, ProductSellingModel.PricingTermUnit
                        FROM PricebookEntry
                        WHERE Id = :oi.PricebookEntryId
                        LIMIT 1
                    ];

                    CommerceOrders.RecordResource itemResource = new CommerceOrders.RecordResource(
                        Schema.OrderItem.SObjectType,
                        'POST'
                    );

                    Map<String, Object> fieldValues = new Map<String, Object>{
                        'OrderId' => '@{refOrder.id}',  // Graph reference like QuoteLineItem example
                        'OrderActionId' => '@{refOrderAction.id}',  // Graph reference to newly created OrderAction
                        'Product2Id' => oi.Product2Id,
                        'PricebookEntryId' => oi.PricebookEntryId,
                        'Quantity' => oi.Quantity,
                        'UnitPrice' => oi.UnitPrice,
                        'ListPrice' => oi.ListPrice,
                        'ServiceDate' => String.valueOf(oi.ServiceDate)
                    };

                    // Add subscription fields for Evergreen products
                    if (pbe.ProductSellingModelId != null && pbe.ProductSellingModel.SellingModelType == 'Evergreen') {
                        if (pbe.ProductSellingModel.PricingTermUnit == 'Months') {
                            fieldValues.put('BillingFrequency2', 'Monthly');
                        } else if (pbe.ProductSellingModel.PricingTermUnit == 'Years') {
                            fieldValues.put('BillingFrequency2', 'Annual');
                        }
                        fieldValues.put('PeriodBoundary', 'Anniversary');
                        System.debug('✅ Setting subscription fields: BillingFrequency2=' + fieldValues.get('BillingFrequency2'));
                    }

                    itemResource.fieldValues = fieldValues;
                    records.add(new CommerceOrders.RecordWithReferenceRequest('refOrderItem' + itemNum++, itemResource));
                }

                // Build GraphRequest
                CommerceOrders.GraphRequest graphRequest = new CommerceOrders.GraphRequest('orderGraph', records);

                // Debug output
                System.debug('========== DEBUG: RCA API Request ==========');
                System.debug('Using CommerceOrders.PlaceOrderExecutor');
                System.debug('Graph ID: ' + graphRequest.graphId);
                System.debug('Number of records: ' + records.size());
                System.debug('==========================================');

                // Create configurationOptions matching the Quote example
                CommerceOrders.ConfigurationOptionsInput configOptions = new CommerceOrders.ConfigurationOptionsInput();
                configOptions.validateProductCatalog = true;
                configOptions.validateAmendRenewCancel = true;
                configOptions.executeConfigurationRules = true;
                configOptions.addDefaultConfiguration = true;

                // Call RCA API using CommerceOrders namespace
                System.debug('Calling CommerceOrders.PlaceOrderExecutor.execute()');
                CommerceOrders.PlaceOrderResult response = CommerceOrders.PlaceOrderExecutor.execute(
                    graphRequest,
                    CommerceOrders.PricingPreferenceEnum.SYSTEM,
                    CommerceOrders.ConfigurationInputEnum.RUNANDBLOCKERRORS,
                    configOptions  // Pass configuration options like Quote example
                );

                System.debug('RCA API Response: ' + response);
                result.success = true;
                result.orderId = req.orderRecord.Id;

            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
                System.debug('❌ Exception: ' + e.getMessage());
                System.debug('Stack trace: ' + e.getStackTraceString());
            }

            results.add(result);
        }

        return results;
    }

    public class Request {
        @InvocableVariable(required=true)
        public Order orderRecord;

        @InvocableVariable(required=true)
        public OrderAction orderActionRecord;

        @InvocableVariable(required=true)
        public List<OrderItem> orderItems;
    }

    public class Result {
        @InvocableVariable
        @AuraEnabled
        public Boolean success;

        @InvocableVariable
        @AuraEnabled
        public String orderId;

        @InvocableVariable
        @AuraEnabled
        public String errorMessage;
    }

    // Wrapper for LWC product display
    public class ProductInfo {
        @AuraEnabled
        public String id;

        @AuraEnabled
        public String productName;

        @AuraEnabled
        public Decimal unitPrice;

        @AuraEnabled
        public String sellingModelType;
    }
}
