/**
 * Test that AppUsageAssignment is created correctly
 *
 * Usage: sf apex run -f scripts/TestAppUsageAssignment.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing AppUsageAssignment Creation');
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

// Get 2 products
List<PricebookEntry> pbes = [
    SELECT Id, Product2.Name
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    LIMIT 2
];

List<String> pricebookEntryIds = new List<String>();
for (PricebookEntry pbe : pbes) {
    pricebookEntryIds.add(pbe.Id);
}

System.debug('📦 Adding ' + pricebookEntryIds.size() + ' products...');

// Call the LWC-callable method
PlaceSalesTransactionFlowAction.Result result =
    PlaceSalesTransactionFlowAction.addProductsToOrder(ord.Id, pricebookEntryIds);

System.debug('');
if (result.success) {
    System.debug('✅ Products added successfully!');

    // Check for AppUsageAssignment
    List<AppUsageAssignment> assignments = [
        SELECT Id, RecordId, AppUsageType
        FROM AppUsageAssignment
        WHERE RecordId = :ord.Id
    ];

    System.debug('');
    System.debug('📋 AppUsageAssignment Records: ' + assignments.size());
    for (AppUsageAssignment aua : assignments) {
        System.debug('   ✅ AppUsageType: ' + aua.AppUsageType);
        System.debug('   ✅ RecordId: ' + aua.RecordId);
    }

    // Verify
    Boolean hasRLM = false;
    for (AppUsageAssignment aua : assignments) {
        if (aua.AppUsageType == 'RevenueLifecycleManagement') {
            hasRLM = true;
        }
    }

    System.debug('');
    System.debug('========================================');
    if (hasRLM) {
        System.debug('✅ SUCCESS! AppUsageAssignment with');
        System.debug('   AppUsageType = RevenueLifecycleManagement');
        System.debug('   was created correctly!');
    } else {
        System.debug('❌ FAILED! No AppUsageAssignment found');
        System.debug('   with AppUsageType = RevenueLifecycleManagement');
    }
    System.debug('========================================');

} else {
    System.debug('❌ FAILED: ' + result.errorMessage);
}

System.debug('');
System.debug('Test Complete');
