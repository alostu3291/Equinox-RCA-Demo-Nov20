/**
 * Simple test to verify Flow deployment and activation logic
 * This creates an Order directly (bypassing checkout service)
 * to avoid AuraHandledException in anonymous Apex
 *
 * Usage: sf apex run -f scripts/TestFlowOnly.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Flow-Based Order Activation');
System.debug('========================================');
System.debug('');

// Create test Account (bypass duplicate rules)
Account acc = new Account(Name = 'FlowTest_' + System.currentTimeMillis());
Database.DMLOptions dml = new Database.DMLOptions();
dml.DuplicateRuleHeader.allowSave = true;
Database.SaveResult sr = Database.insert(acc, dml);
acc.Id = sr.getId();
System.debug('✅ Account created: ' + acc.Id);

// Create test Contact (bypass duplicate rules)
Contact con = new Contact(
    FirstName = 'Flow',
    LastName = 'Test_' + System.currentTimeMillis(),
    AccountId = acc.Id,
    Email = 'flow.test.' + System.currentTimeMillis() + '@equinox.test'
);
Database.SaveResult conSr = Database.insert(con, dml);
con.Id = conSr.getId();
System.debug('✅ Contact created: ' + con.Id);

// Get Standard Pricebook
Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];

// Create Order with billing/shipping addresses
Order ord = new Order(
    AccountId = acc.Id,
    EffectiveDate = Date.today(),
    Pricebook2Id = pb.Id,
    Status = 'Draft',
    Type = 'New',
    BillToContactId = con.Id,
    ShipToContactId = con.Id,
    // Billing Address
    BillingStreet = '123 Flow Test Street',
    BillingCity = 'New York',
    BillingState = 'NY',
    BillingPostalCode = '10001',
    BillingCountry = 'United States',
    // Shipping Address
    ShippingStreet = '123 Flow Test Street',
    ShippingCity = 'New York',
    ShippingState = 'NY',
    ShippingPostalCode = '10001',
    ShippingCountry = 'United States'
);
insert ord;

System.debug('✅ Order created: ' + ord.Id);
System.debug('   Status: Draft');
System.debug('');

// Get available products
List<PricebookEntry> pbes = [
    SELECT Id, Product2Id, UnitPrice
    FROM PricebookEntry
    WHERE Pricebook2Id = :pb.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    LIMIT 2
];

System.debug('Step 1: Adding Products to Order');
System.debug('=================================');

// Use the proven addProductsToOrder method
List<String> pbeIds = new List<String>();
for (PricebookEntry pbe : pbes) {
    pbeIds.add(pbe.Id);
}

System.debug('Adding ' + pbeIds.size() + ' products...');

// Call PlaceSalesTransactionFlowAction directly
PlaceSalesTransactionFlowAction.Result result =
    PlaceSalesTransactionFlowAction.addProductsToOrder(ord.Id, pbeIds);

if (!result.success) {
    System.debug('❌ FAILED: ' + result.errorMessage);
    return;
}

System.debug('✅ Products added successfully');
System.debug('');

// Verify OrderItems
List<OrderItem> items = [
    SELECT Id, Product2.Name
    FROM OrderItem
    WHERE OrderId = :ord.Id
];

System.debug('Products on Order: ' + items.size());
for (OrderItem item : items) {
    System.debug('  - ' + item.Product2.Name);
}

System.debug('');
System.debug('Step 2: Verify AppUsageAssignment');
System.debug('==================================');

List<AppUsageAssignment> assignments = [
    SELECT Id, AppUsageType
    FROM AppUsageAssignment
    WHERE RecordId = :ord.Id
];

Boolean hasRLM = false;
for (AppUsageAssignment aua : assignments) {
    System.debug('✅ AppUsageAssignment found');
    System.debug('   AppUsageType: ' + aua.AppUsageType);
    if (aua.AppUsageType == 'RevenueLifecycleManagement') {
        hasRLM = true;
    }
}

if (!hasRLM) {
    System.debug('❌ No RevenueLifecycleManagement AppUsageAssignment');
    return;
}

System.debug('');
System.debug('Step 3: Check Order Status');
System.debug('===========================');

Order currentOrder = [
    SELECT Id, OrderNumber, Status, LastModifiedDate
    FROM Order
    WHERE Id = :ord.Id
];

System.debug('Order: ' + currentOrder.OrderNumber);
System.debug('Status: ' + currentOrder.Status);
System.debug('Last Modified: ' + currentOrder.LastModifiedDate);

System.debug('');
System.debug('Step 4: Flow Activation Timeline');
System.debug('=================================');

System.debug('The "Activate_Order_After_Tax_Calculation" Flow will:');
System.debug('  1. Detect this Order (Status = Draft)');
System.debug('  2. Schedule activation for 2 minutes from now');
System.debug('  3. Update Status to "Activated" after 2 minutes');
System.debug('  4. Trigger RLM to create Assets');
System.debug('');

// Calculate expected activation time
Datetime expectedActivation = currentOrder.LastModifiedDate.addMinutes(2);
System.debug('Expected Activation Time: ' + expectedActivation);
System.debug('Current Time: ' + System.now());

System.debug('');
System.debug('========================================');
System.debug('✅ FLOW TEST COMPLETE');
System.debug('========================================');
System.debug('');
System.debug('To verify the Flow activated the Order:');
System.debug('  1. Wait 2+ minutes');
System.debug('  2. Run: sf apex run -f scripts/VerifyActivation.apex -o Equinox');
System.debug('');
System.debug('Or check manually:');
System.debug('  1. Navigate to Order: ' + currentOrder.OrderNumber);
System.debug('  2. After 2 minutes, Status should be "Activated"');
System.debug('  3. Assets should be created on the Account');
System.debug('========================================');
