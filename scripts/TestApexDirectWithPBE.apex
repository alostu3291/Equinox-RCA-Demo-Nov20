/**
 * Test Apex action directly with PricebookEntry IDs (bypass Flow)
 *
 * Usage: sf apex run -f scripts/TestApexDirectWithPBE.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Apex Direct (with PBE IDs)');
System.debug('========================================');

// Create Account
Account acc = new Account(Name = 'Test - ' + DateTime.now().getTime());
insert acc;
System.debug('✅ Account: ' + acc.Id);

// Create Order
Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];
Order ord = new Order(
    AccountId = acc.Id,
    EffectiveDate = Date.today(),
    Pricebook2Id = pb.Id,
    Status = 'Draft',
    Type = 'New'
);
insert ord;
System.debug('✅ Order: ' + ord.Id);

// Get specific products (simulating user selection)
List<PricebookEntry> pbes = [
    SELECT Id, Product2Id, UnitPrice, Product2.Name
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    LIMIT 2
];

System.debug('');
System.debug('📦 Selected Products:');
for (PricebookEntry pbe : pbes) {
    System.debug('   - ' + pbe.Product2.Name + ' (PBE: ' + pbe.Id + ')');
}

// Build OrderItems from selected PricebookEntries
List<OrderItem> orderItems = new List<OrderItem>();
for (PricebookEntry pbe : pbes) {
    orderItems.add(new OrderItem(
        OrderId = ord.Id,
        Product2Id = pbe.Product2Id,
        PricebookEntryId = pbe.Id,
        Quantity = 1,
        UnitPrice = pbe.UnitPrice,
        ListPrice = pbe.UnitPrice,
        ServiceDate = Date.today()
    ));
}

// Call Apex action directly
System.debug('');
System.debug('📦 Calling Apex with ' + orderItems.size() + ' OrderItems...');

PlaceSalesTransactionFlowAction.Request req = new PlaceSalesTransactionFlowAction.Request();
req.orderRecord = ord;
req.orderActionRecord = new OrderAction(OrderId = ord.Id, Type = 'Add');
req.orderItems = orderItems;

List<PlaceSalesTransactionFlowAction.Result> results =
    PlaceSalesTransactionFlowAction.placeSalesTransaction(
        new List<PlaceSalesTransactionFlowAction.Request>{ req }
    );

PlaceSalesTransactionFlowAction.Result result = results[0];

if (result.success) {
    System.debug('');
    System.debug('✅ SUCCESS!');

    // Query created OrderItems
    List<OrderItem> items = [
        SELECT Id, Product2.Name, ServiceDate, BillingFrequency2, PeriodBoundary, Quantity, UnitPrice
        FROM OrderItem
        WHERE OrderId = :result.orderId
    ];

    System.debug('📦 OrderItems created: ' + items.size());
    for (OrderItem item : items) {
        System.debug('   - ' + item.Product2.Name);
        System.debug('     Quantity: ' + item.Quantity);
        System.debug('     BillingFrequency2: ' + item.BillingFrequency2);
        System.debug('     PeriodBoundary: ' + item.PeriodBoundary);
    }
} else {
    System.debug('❌ FAILED: ' + result.errorMessage);
}

System.debug('');
System.debug('========================================');
System.debug('Test Complete');
System.debug('========================================');
