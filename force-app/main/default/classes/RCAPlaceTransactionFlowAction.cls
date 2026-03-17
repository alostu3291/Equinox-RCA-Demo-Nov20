/**
 * Simplified Flow Action for adding products to Orders
 * Takes just an Order ID, queries products, calls PlaceTransaction API
 */
public class RCAPlaceTransactionFlowAction {

    @InvocableMethod(
        label='Add All Products to Order'
        description='Adds all products from the Order pricebook using PlaceTransaction API'
        category='Revenue Cloud'
    )
    public static List<FlowResult> addAllProductsToOrder(List<FlowInput> inputs) {
        List<FlowResult> results = new List<FlowResult>();

        for (FlowInput input : inputs) {
            FlowResult result = new FlowResult();

            try {
                // Get Order
                Order ord = [SELECT Id, Pricebook2Id FROM Order WHERE Id = :input.orderId LIMIT 1];

                // Get all products from Order's Pricebook
                List<PricebookEntry> pbes = [
                    SELECT Id, Product2Id, UnitPrice
                    FROM PricebookEntry
                    WHERE Pricebook2Id = :ord.Pricebook2Id
                    AND IsActive = true
                    AND ProductSellingModelId != null
                    LIMIT 10
                ];

                if (pbes.isEmpty()) {
                    result.success = false;
                    result.errorMessage = 'No products found in Order pricebook';
                    results.add(result);
                    continue;
                }

                // Build OrderItemRequests
                List<RCAPlaceTransactionService.OrderItemRequest> items = new List<RCAPlaceTransactionService.OrderItemRequest>();

                for (PricebookEntry pbe : pbes) {
                    RCAPlaceTransactionService.OrderItemRequest item = new RCAPlaceTransactionService.OrderItemRequest();
                    item.productId = pbe.Product2Id;
                    item.pricebookEntryId = pbe.Id;
                    item.quantity = 1;
                    item.unitPrice = pbe.UnitPrice;
                    item.listPrice = pbe.UnitPrice;
                    item.serviceDate = Date.today();
                    items.add(item);
                }

                // Call PlaceTransaction
                RCAPlaceTransactionService.PlaceTransactionResult apiResult =
                    RCAPlaceTransactionService.placeTransactionSync(input.orderId, items);

                result.success = apiResult.success;
                result.orderId = apiResult.orderId;
                result.errorMessage = apiResult.errorMessage;

            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
                System.debug('❌ Exception: ' + e.getMessage());
            }

            results.add(result);
        }

        return results;
    }

    public class FlowInput {
        @InvocableVariable(label='Order ID' required=true)
        public String orderId;
    }

    public class FlowResult {
        @InvocableVariable
        public Boolean success;

        @InvocableVariable
        public String orderId;

        @InvocableVariable
        public String errorMessage;
    }

}
