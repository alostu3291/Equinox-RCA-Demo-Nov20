/**
 * Test Flow calling RCA PlaceSalesTransaction API with specific PricebookEntry IDs
 *
 * Usage: sf apex run -f scripts/TestFlowWithPricebookEntryIds.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Flow → RCA API (with PBE IDs)');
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

// Get specific products to add (user would select these in UI)
List<PricebookEntry> pbes = [
    SELECT Id, Product2Id, UnitPrice, Product2.Name, ProductSellingModel.SellingModelType
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    LIMIT 2
];

System.debug('');
System.debug('📦 Selected Products to Add:');
List<String> pbeIds = new List<String>();
for (PricebookEntry pbe : pbes) {
    pbeIds.add(pbe.Id);
    System.debug('   - ' + pbe.Product2.Name + ' (' + pbe.ProductSellingModel.SellingModelType + ')');
}

// Call Flow with PricebookEntry IDs
System.debug('');
System.debug('📦 Calling Flow with ' + pbeIds.size() + ' PricebookEntry IDs...');

// Build Flow inputs
Map<String, Object> flowInputs = new Map<String, Object>{
    'varOrderId' => ord.Id,
    'varPricebookEntryIds' => pbeIds
};

// Call Flow
Flow.Interview flowInterview = Flow.Interview.createInterview('Add_Products_To_Order_PlaceTransaction', flowInputs);
flowInterview.start();

System.debug('');
System.debug('✅ Flow completed!');

// Query OrderItems created
List<OrderItem> items = [
    SELECT Id, Product2.Name, ServiceDate, BillingFrequency2, PeriodBoundary, Quantity, UnitPrice
    FROM OrderItem
    WHERE OrderId = :ord.Id
];

System.debug('');
System.debug('📦 OrderItems created: ' + items.size());
for (OrderItem item : items) {
    System.debug('   - ' + item.Product2.Name);
    System.debug('     Quantity: ' + item.Quantity);
    System.debug('     UnitPrice: ' + item.UnitPrice);
    System.debug('     ServiceDate: ' + item.ServiceDate);
    System.debug('     BillingFrequency2: ' + item.BillingFrequency2);
    System.debug('     PeriodBoundary: ' + item.PeriodBoundary);
}

System.debug('');
System.debug('========================================');
System.debug('Test Complete');
System.debug('========================================');
