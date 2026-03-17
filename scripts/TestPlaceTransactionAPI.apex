/**
 * Test script for RCAPlaceTransactionService
 * This demonstrates adding products to an EXISTING order
 *
 * Usage: sf apex run -f scripts/TestPlaceTransactionAPI.apex -o Equinox
 */

// Step 1: Get test data
Account testAccount = [SELECT Id FROM Account LIMIT 1];
Pricebook2 standardPB = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];

// Step 2: Create Order via DML
Order newOrder = new Order(
    AccountId = testAccount.Id,
    EffectiveDate = Date.today(),
    Pricebook2Id = standardPB.Id,
    Status = 'Draft',
    Type = 'New'
);
insert newOrder;

System.debug('✅ Created Order via DML: ' + newOrder.Id);

// Step 3: Get a product with ProductSellingModel
PricebookEntry membershipPBE = [
    SELECT Id, Product2Id, Product2.Name, UnitPrice, ProductSellingModel.Name, ProductSellingModel.PricingTermUnit
    FROM PricebookEntry
    WHERE Pricebook2Id = :standardPB.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    ORDER BY Product2.Name
    LIMIT 1
];

System.debug('Product: ' + membershipPBE.Product2.Name);
System.debug('PSM: ' + membershipPBE.ProductSellingModel.Name);
System.debug('PricingTermUnit: ' + membershipPBE.ProductSellingModel.PricingTermUnit);

// Step 4: Build OrderItemRequest for PlaceTransaction
List<RCAPlaceTransactionService.OrderItemRequest> items = new List<RCAPlaceTransactionService.OrderItemRequest>();

RCAPlaceTransactionService.OrderItemRequest membershipItem = new RCAPlaceTransactionService.OrderItemRequest();
membershipItem.productId = membershipPBE.Product2Id;
membershipItem.pricebookEntryId = membershipPBE.Id;
membershipItem.quantity = 1;
membershipItem.unitPrice = membershipPBE.UnitPrice;
membershipItem.listPrice = membershipPBE.UnitPrice;
membershipItem.serviceDate = Date.today();
items.add(membershipItem);

// Step 5: Call PlaceTransaction API to add products
System.debug('📦 Calling PlaceTransaction API to add products to Order ' + newOrder.Id);

RCAPlaceTransactionService.PlaceTransactionResult result =
    RCAPlaceTransactionService.placeTransactionSync(newOrder.Id, items);

// Step 6: Check results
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

    System.debug('📦 Order Items created:');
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
