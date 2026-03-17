/**
 * Invocable method wrapper for RCAPlaceTransactionService
 * Allows Flows to call PlaceTransaction API to add products to Orders
 */
public class RCAPlaceTransactionInvocable {

    @InvocableMethod(
        label='Add Products to Order (PlaceTransaction)'
        description='Adds products to an existing Order using RCA PlaceTransaction API'
        category='Revenue Cloud'
    )
    public static List<PlaceTransactionResult> addProductsToOrder(List<PlaceTransactionRequest> requests) {
        List<PlaceTransactionResult> results = new List<PlaceTransactionResult>();

        for (PlaceTransactionRequest request : requests) {
            PlaceTransactionResult result = new PlaceTransactionResult();

            try {
                // Build OrderItemRequests from Flow inputs
                List<RCAPlaceTransactionService.OrderItemRequest> items = new List<RCAPlaceTransactionService.OrderItemRequest>();

                for (OrderLineInput lineInput : request.orderLines) {
                    RCAPlaceTransactionService.OrderItemRequest item = new RCAPlaceTransactionService.OrderItemRequest();
                    item.productId = lineInput.productId;
                    item.pricebookEntryId = lineInput.pricebookEntryId;
                    item.quantity = lineInput.quantity;
                    item.unitPrice = lineInput.unitPrice;
                    item.listPrice = lineInput.listPrice;
                    item.serviceDate = lineInput.serviceDate != null ? lineInput.serviceDate : Date.today();
                    items.add(item);
                }

                // Call PlaceTransaction synchronously
                RCAPlaceTransactionService.PlaceTransactionResult apiResult =
                    RCAPlaceTransactionService.placeTransactionSync(request.orderId, items);

                // Map result
                result.success = apiResult.success;
                result.orderId = apiResult.orderId;
                result.errorMessage = apiResult.errorMessage;

                if (apiResult.success) {
                    System.debug('✅ PlaceTransaction Success for Order: ' + apiResult.orderId);
                } else {
                    System.debug('❌ PlaceTransaction Failed: ' + apiResult.errorMessage);
                }

            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
                System.debug('❌ Exception in addProductsToOrder: ' + e.getMessage());
            }

            results.add(result);
        }

        return results;
    }

    // ==================== INPUT/OUTPUT CLASSES ====================

    public class PlaceTransactionRequest {
        @InvocableVariable(label='Order ID' description='The Order to add products to' required=true)
        public String orderId;

        @InvocableVariable(label='Order Lines' description='Products to add to the Order' required=true)
        public List<OrderLineInput> orderLines;
    }

    public class OrderLineInput {
        @InvocableVariable(label='Product ID' required=true)
        public String productId;

        @InvocableVariable(label='Pricebook Entry ID' required=true)
        public String pricebookEntryId;

        @InvocableVariable(label='Quantity' required=true)
        public Decimal quantity;

        @InvocableVariable(label='Unit Price' required=true)
        public Decimal unitPrice;

        @InvocableVariable(label='List Price' required=true)
        public Decimal listPrice;

        @InvocableVariable(label='Service Date' description='Start date for subscription products')
        public Date serviceDate;
    }

    public class PlaceTransactionResult {
        @InvocableVariable(label='Success' description='Whether the operation succeeded')
        public Boolean success;

        @InvocableVariable(label='Order ID' description='The Order ID')
        public String orderId;

        @InvocableVariable(label='Error Message' description='Error message if failed')
        public String errorMessage;
    }

}
