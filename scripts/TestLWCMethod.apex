/**
 * Test the LWC-callable Apex method
 * This demonstrates how the LWC will call the Apex
 *
 * Usage: sf apex run -f scripts/TestLWCMethod.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing LWC-callable Apex Method');
System.debug('========================================');

// Create test data
Account acc = new Account(Name = 'Test - ' + DateTime.now().getTime());
insert acc;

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

// Get PricebookEntry IDs (simulating user selection)
List<PricebookEntry> pbes = [
    SELECT Id, Product2.Name
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    LIMIT 2
];

List<String> pricebookEntryIds = new List<String>();
System.debug('');
System.debug('📦 Selected PricebookEntries:');
for (PricebookEntry pbe : pbes) {
    pricebookEntryIds.add(pbe.Id);
    System.debug('   - ' + pbe.Product2.Name + ' (' + pbe.Id + ')');
}

// Call the LWC-callable method (this is what LWC will call)
System.debug('');
System.debug('📦 Calling addProductsToOrder() with ' + pricebookEntryIds.size() + ' PricebookEntry IDs...');

PlaceSalesTransactionFlowAction.Result result =
    PlaceSalesTransactionFlowAction.addProductsToOrder(ord.Id, pricebookEntryIds);

System.debug('');
if (result.success) {
    System.debug('✅ SUCCESS!');
    System.debug('   Order: ' + result.orderId);

    // Query created OrderItems
    List<OrderItem> items = [
        SELECT Id, Product2.Name, Quantity, UnitPrice, ServiceDate, BillingFrequency2, PeriodBoundary
        FROM OrderItem
        WHERE OrderId = :result.orderId
    ];

    System.debug('');
    System.debug('📦 OrderItems created: ' + items.size());
    for (OrderItem item : items) {
        System.debug('   - ' + item.Product2.Name);
        System.debug('     Quantity: ' + item.Quantity + ' (always 1)');
        System.debug('     UnitPrice: ' + item.UnitPrice);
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
