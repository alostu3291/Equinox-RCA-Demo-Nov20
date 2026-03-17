/**
 * Complete workflow test: Account → Order → Flow/Invocable → PlaceTransaction
 * This demonstrates the preferred pattern: DML first, then API via invocable
 *
 * Usage: sf apex run -f scripts/TestFullWorkflow_AccountOrderFlow.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Complete Workflow');
System.debug('========================================');

// ==================== STEP 1: Create Account via DML ====================
System.debug('');
System.debug('STEP 1: Creating Account via DML...');

Account testAccount = new Account(
    Name = 'Test Member - ' + DateTime.now().format('yyyy-MM-dd HH:mm:ss')
);
insert testAccount;

System.debug('✅ Created Account: ' + testAccount.Id);
System.debug('   Name: ' + testAccount.Name);

// ==================== STEP 2: Create Order via DML ====================
System.debug('');
System.debug('STEP 2: Creating Order via DML...');

Pricebook2 standardPB = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];

Order newOrder = new Order(
    AccountId = testAccount.Id,
    EffectiveDate = Date.today(),
    Pricebook2Id = standardPB.Id,
    Status = 'Draft',
    Type = 'New'
);
insert newOrder;

System.debug('✅ Created Order: ' + newOrder.Id);
System.debug('   Account: ' + testAccount.Id);
System.debug('   EffectiveDate: ' + newOrder.EffectiveDate);
System.debug('   Status: ' + newOrder.Status);

// ==================== STEP 3: Get Products ====================
System.debug('');
System.debug('STEP 3: Getting products with ProductSellingModel...');

List<PricebookEntry> pbes = [
    SELECT Id, Product2Id, Product2.Name, UnitPrice, ProductSellingModel.Name, ProductSellingModel.PricingTermUnit
    FROM PricebookEntry
    WHERE Pricebook2Id = :standardPB.Id
    AND IsActive = true
    AND ProductSellingModelId != null
    ORDER BY Product2.Name
    LIMIT 2
];

System.debug('Found ' + pbes.size() + ' products:');
for (PricebookEntry pbe : pbes) {
    System.debug('   - ' + pbe.Product2.Name + ' (PSM: ' + pbe.ProductSellingModel.Name + ')');
}

// ==================== STEP 4: Call Invocable Method (simulates Flow) ====================
System.debug('');
System.debug('STEP 4: Calling Invocable Method (simulates Flow calling PlaceTransaction)...');

// Build input for invocable method
RCAPlaceTransactionInvocable.PlaceTransactionRequest invocableRequest =
    new RCAPlaceTransactionInvocable.PlaceTransactionRequest();
invocableRequest.orderId = newOrder.Id;
invocableRequest.orderLines = new List<RCAPlaceTransactionInvocable.OrderLineInput>();

// Add products to order lines
for (PricebookEntry pbe : pbes) {
    RCAPlaceTransactionInvocable.OrderLineInput lineInput = new RCAPlaceTransactionInvocable.OrderLineInput();
    lineInput.productId = pbe.Product2Id;
    lineInput.pricebookEntryId = pbe.Id;
    lineInput.quantity = 1;
    lineInput.unitPrice = pbe.UnitPrice;
    lineInput.listPrice = pbe.UnitPrice;
    lineInput.serviceDate = Date.today();
    invocableRequest.orderLines.add(lineInput);
}

System.debug('Calling RCAPlaceTransactionInvocable.addProductsToOrder()...');

// Call invocable method
List<RCAPlaceTransactionInvocable.PlaceTransactionRequest> requests =
    new List<RCAPlaceTransactionInvocable.PlaceTransactionRequest>{ invocableRequest };

List<RCAPlaceTransactionInvocable.PlaceTransactionResult> results =
    RCAPlaceTransactionInvocable.addProductsToOrder(requests);

// ==================== STEP 5: Check Results ====================
System.debug('');
System.debug('STEP 5: Checking results...');

RCAPlaceTransactionInvocable.PlaceTransactionResult result = results[0];

if (result.success) {
    System.debug('✅ PlaceTransaction SUCCESS!');
    System.debug('   Order ID: ' + result.orderId);

    // Query OrderItems to verify
    List<OrderItem> orderItems = [
        SELECT Id, Product2.Name, Quantity, UnitPrice,
               ServiceDate, PeriodBoundary, BillingFrequency2, ProductSellingModelId
        FROM OrderItem
        WHERE OrderId = :result.orderId
    ];

    System.debug('');
    System.debug('📦 Order Items created: ' + orderItems.size());
    for (OrderItem oi : orderItems) {
        System.debug('   - ' + oi.Product2.Name);
        System.debug('     Quantity: ' + oi.Quantity);
        System.debug('     UnitPrice: ' + oi.UnitPrice);
        System.debug('     ServiceDate: ' + oi.ServiceDate);
        System.debug('     PeriodBoundary: ' + oi.PeriodBoundary);
        System.debug('     BillingFrequency2: ' + oi.BillingFrequency2);
    }

    // Query OrderAction
    List<OrderAction> orderActions = [
        SELECT Id, Type
        FROM OrderAction
        WHERE OrderId = :result.orderId
    ];

    System.debug('');
    System.debug('🔧 OrderActions created: ' + orderActions.size());
    for (OrderAction oa : orderActions) {
        System.debug('   - Type: ' + oa.Type);
    }

    // Query AppUsageAssignment
    List<AppUsageAssignment> appUsages = [
        SELECT Id, AppUsageType
        FROM AppUsageAssignment
        WHERE RecordId = :result.orderId
    ];

    System.debug('');
    System.debug('🎯 AppUsageAssignments: ' + appUsages.size());
    for (AppUsageAssignment aua : appUsages) {
        System.debug('   - Type: ' + aua.AppUsageType);
    }

} else {
    System.debug('❌ PlaceTransaction FAILED');
    System.debug('   Error: ' + result.errorMessage);
}

System.debug('');
System.debug('========================================');
System.debug('Test Complete');
System.debug('========================================');
