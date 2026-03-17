/**
 * Test Flow calling RCA PlaceSalesTransaction API
 *
 * Usage: sf apex run -f scripts/TestFlowWithRCAAPI.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Flow → RCA API');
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

// Call Flow Action directly (simulates Flow)
System.debug('');
System.debug('📦 Calling RCA API via Apex action...');

// Get products
List<PricebookEntry> pbes = [
    SELECT Id, Product2Id, UnitPrice
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    LIMIT 2
];

System.debug('Found ' + pbes.size() + ' products');

// Build request
PlaceSalesTransactionFlowAction.Request req = new PlaceSalesTransactionFlowAction.Request();
req.orderRecord = ord;
req.orderActionRecord = new OrderAction(OrderId = ord.Id, Type = 'Add');
req.orderItems = new List<OrderItem>();

for (PricebookEntry pbe : pbes) {
    OrderItem oi = new OrderItem();
    oi.OrderId = ord.Id;
    oi.Product2Id = pbe.Product2Id;
    oi.PricebookEntryId = pbe.Id;
    oi.Quantity = 1;
    oi.UnitPrice = pbe.UnitPrice;
    oi.ListPrice = pbe.UnitPrice;
    oi.ServiceDate = Date.today();
    req.orderItems.add(oi);
}

// Call Apex action
List<PlaceSalesTransactionFlowAction.Result> results =
    PlaceSalesTransactionFlowAction.placeSalesTransaction(
        new List<PlaceSalesTransactionFlowAction.Request>{ req }
    );

// Check result
PlaceSalesTransactionFlowAction.Result result = results[0];

if (result.success) {
    System.debug('✅ RCA API SUCCESS!');
    System.debug('   Order: ' + result.orderId);

    // Query OrderItems
    List<OrderItem> items = [
        SELECT Id, Product2.Name, ServiceDate, BillingFrequency2, PeriodBoundary
        FROM OrderItem
        WHERE OrderId = :result.orderId
    ];

    System.debug('');
    System.debug('📦 OrderItems created: ' + items.size());
    for (OrderItem item : items) {
        System.debug('   - ' + item.Product2.Name);
        System.debug('     ServiceDate: ' + item.ServiceDate);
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
