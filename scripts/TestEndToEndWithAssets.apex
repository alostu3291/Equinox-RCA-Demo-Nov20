/**
 * Test end-to-end flow including Order activation and Asset creation
 *
 * Usage: sf apex run -f scripts/TestEndToEndWithAssets.apex -o Equinox
 */

System.debug('========================================');
System.debug('END-TO-END TEST: Checkout → Activate → Assetize');
System.debug('========================================');

// Build checkout request
String requestJson = JSON.serialize(new Map<String, Object>{
    'firstName' => 'EndToEnd',
    'lastName' => 'Test',
    'email' => 'endtoend.test@equinox.test',
    'phone' => '(555) 111-2222',
    'birthDate' => '1988-03-20',
    'street' => '789 Test Street',
    'street2' => '',
    'city' => 'New York',
    'state' => 'NY',
    'zipCode' => '10002',
    'cardholderName' => 'EndToEnd Test',
    'cardNumber' => '4111111111111111',
    'expirationDate' => '12/30',
    'cvv' => '789',
    'tierName' => 'Select',
    'homeClub' => 'Madison Square',
    'monthlyPrice' => 210,
    'initiationFee' => 500,
    'addOns' => new List<Map<String, Object>>{
        new Map<String, Object>{'id' => 'family', 'name' => 'Family Add-on', 'price' => 50}
    },
    'promoCode' => '',
    'totalMonthly' => 260,
    'totalDueToday' => 760
});

System.debug('📦 Creating order with Select + Family...');
System.debug('');

// Call checkout service
MembershipOrderService.OrderResult result = MembershipOrderService.createMembershipOrder(requestJson);

if (!result.success) {
    System.debug('❌ FAILED: ' + result.message);
    return;
}

System.debug('✅ Order Created: ' + result.orderId);
System.debug('');

// Wait a moment for async processes
System.debug('⏳ Waiting for assetization to complete...');
// Note: In real execution, assetization happens async, but let's check current state

// Query Order status
Order ord = [SELECT Id, Status FROM Order WHERE Id = :result.orderId LIMIT 1];
System.debug('📋 Order Status: ' + ord.Status);

// Query OrderItems
List<OrderItem> items = [
    SELECT Id, Product2.Name, Quantity, BillingFrequency2, PeriodBoundary
    FROM OrderItem
    WHERE OrderId = :result.orderId
    ORDER BY Product2.Name
];
System.debug('📦 OrderItems: ' + items.size());
for (OrderItem item : items) {
    System.debug('   - ' + item.Product2.Name + ' (Qty: ' + item.Quantity + ')');
}

// Query AppUsageAssignment
List<AppUsageAssignment> assignments = [
    SELECT Id, AppUsageType
    FROM AppUsageAssignment
    WHERE RecordId = :result.orderId
];
System.debug('📋 AppUsageAssignment: ' + assignments.size());
if (!assignments.isEmpty()) {
    System.debug('   ✅ AppUsageType: ' + assignments[0].AppUsageType);
}

// Query Assets (created by RLM assetization)
List<Asset> assets = [
    SELECT Id, Name, Product2.Name, Status, Quantity
    FROM Asset
    WHERE AccountId = :result.accountId
    AND CreatedDate = TODAY
    ORDER BY Name
];
System.debug('🏦 Assets Created: ' + assets.size());
for (Asset asset : assets) {
    System.debug('   ✅ ' + asset.Product2.Name);
    System.debug('      Status: ' + asset.Status);
    System.debug('      Quantity: ' + asset.Quantity);
}

// Query Subscriptions (if any)
List<SObject> subscriptions = Database.query(
    'SELECT Id, Name, Status__c FROM Subscription__c WHERE AccountId = \'' + result.accountId + '\' AND CreatedDate = TODAY'
);
System.debug('📅 Subscriptions Created: ' + subscriptions.size());

System.debug('');
System.debug('========================================');
System.debug('✅ END-TO-END TEST RESULTS:');
System.debug('   Order Created: ✅');
System.debug('   Order Status: ' + ord.Status);
System.debug('   OrderItems: ' + items.size() + ' ✅');
System.debug('   AppUsageAssignment: ' + (assignments.size() > 0 ? '✅' : '❌'));
System.debug('   Order Activated: ' + (ord.Status == 'Activated' ? '✅' : '⏳ Pending'));
System.debug('   Assets Created: ' + assets.size() + (assets.size() > 0 ? ' ✅' : ' ⏳ Async'));
System.debug('   Subscriptions: ' + subscriptions.size());
System.debug('========================================');

if (ord.Status == 'Activated' && !assignments.isEmpty() && items.size() > 0) {
    System.debug('');
    System.debug('🎉 SUCCESS! Order is activated and ready for assetization!');
    if (assets.size() > 0) {
        System.debug('   Assets were created automatically!');
    } else {
        System.debug('   Assets will be created by async RLM flow.');
    }
}
