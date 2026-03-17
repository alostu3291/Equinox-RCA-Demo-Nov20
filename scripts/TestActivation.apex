/**
 * Simple test for Order activation
 *
 * Usage: sf apex run -f scripts/TestActivation.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Order Activation');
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

System.debug('✅ Order Created: ' + ord.Id);
System.debug('   Status: Draft');

// Get 2 products
List<PricebookEntry> pbes = [
    SELECT Id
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

// Add products
PlaceSalesTransactionFlowAction.Result result =
    PlaceSalesTransactionFlowAction.addProductsToOrder(ord.Id, pricebookEntryIds);

if (!result.success) {
    System.debug('❌ Failed to add products: ' + result.errorMessage);
    return;
}

System.debug('✅ Products added successfully');
System.debug('');

// Now activate the Order
System.debug('🚀 Activating Order...');
Order orderToActivate = [SELECT Id, Status FROM Order WHERE Id = :ord.Id LIMIT 1];
orderToActivate.Status = 'Activated';
update orderToActivate;

// Re-query to confirm
Order activatedOrder = [SELECT Id, Status FROM Order WHERE Id = :ord.Id LIMIT 1];

System.debug('');
System.debug('========================================');
System.debug('✅ Order Status: ' + activatedOrder.Status);

if (activatedOrder.Status == 'Activated') {
    System.debug('✅ SUCCESS! Order is now Activated');
    System.debug('   This will trigger RLM assetization flow');
    System.debug('   Assets and Billing Schedules will be created');
} else {
    System.debug('❌ Order not activated. Status: ' + activatedOrder.Status);
}
System.debug('========================================');
