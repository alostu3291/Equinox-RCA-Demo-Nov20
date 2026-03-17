/**
 * Step 2: Add products to existing Order using PlaceTransaction API
 * Replace ORDER_ID with the ID from Step 1
 *
 * Usage: sf apex run -f scripts/TestPlaceTransactionAPI_Step2.apex -o Equinox
 */

// ⚠️ Replace with your Order ID from Step 1
String orderId = '801KZ000000J42nYAC';  // <-- CHANGE THIS

// Get test data
Order existingOrder = [SELECT Id, Pricebook2Id FROM Order WHERE Id = :orderId];

// Get a product with ProductSellingModel
PricebookEntry pbe = [
    SELECT Id, Product2Id, Product2.Name, UnitPrice, ProductSellingModel.Name, ProductSellingModel.PricingTermUnit
    FROM PricebookEntry
    WHERE Pricebook2Id = :existingOrder.Pricebook2Id
    AND IsActive = true
    AND ProductSellingModelId != null
    ORDER BY Product2.Name
    LIMIT 1
];

System.debug('📦 Adding product to Order: ' + orderId);
System.debug('   Product: ' + pbe.Product2.Name);
System.debug('   PSM: ' + pbe.ProductSellingModel.Name);
System.debug('   PricingTermUnit: ' + pbe.ProductSellingModel.PricingTermUnit);

// Build OrderItemRequest
List<RCAPlaceTransactionService.OrderItemRequest> items = new List<RCAPlaceTransactionService.OrderItemRequest>();

RCAPlaceTransactionService.OrderItemRequest item = new RCAPlaceTransactionService.OrderItemRequest();
item.productId = pbe.Product2Id;
item.pricebookEntryId = pbe.Id;
item.quantity = 1;
item.unitPrice = pbe.UnitPrice;
item.listPrice = pbe.UnitPrice;
item.serviceDate = Date.today();
items.add(item);

// Call PlaceTransaction API
RCAPlaceTransactionService.PlaceTransactionResult result =
    RCAPlaceTransactionService.placeTransactionSync(orderId, items);

// Check results
if (result.success) {
    System.debug('✅ PlaceTransaction SUCCESS!');
    System.debug('   Order ID: ' + result.orderId);
    System.debug('   Status Code: ' + result.statusCode);

    // Query OrderItems to verify
    List<OrderItem> orderItems = [
        SELECT Id, Product2.Name, Quantity, UnitPrice,
               ServiceDate, PeriodBoundary, BillingFrequency2
        FROM OrderItem
        WHERE OrderId = :result.orderId
    ];

    System.debug('');
    System.debug('📦 Order Items created: ' + orderItems.size());
    for (OrderItem oi : orderItems) {
        System.debug('   - ' + oi.Product2.Name);
        System.debug('     ServiceDate: ' + oi.ServiceDate);
        System.debug('     PeriodBoundary: ' + oi.PeriodBoundary);
        System.debug('     BillingFrequency2: ' + oi.BillingFrequency2);
    }

} else {
    System.debug('❌ PlaceTransaction FAILED');
    System.debug('   Error: ' + result.errorMessage);
    System.debug('   Status Code: ' + result.statusCode);
}
