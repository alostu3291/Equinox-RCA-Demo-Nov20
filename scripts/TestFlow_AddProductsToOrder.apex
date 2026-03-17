/**
 * Test script for Flow: Add Products To Order
 * Creates Account → Order → Calls Flow → Verifies OrderItems created
 *
 * Usage: sf apex run -f scripts/TestFlow_AddProductsToOrder.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Flow: Add Products To Order');
System.debug('========================================');

// Step 1: Create Account
Account testAccount = new Account(
    Name = 'Flow Test - ' + DateTime.now().format('HH:mm:ss')
);
insert testAccount;
System.debug('✅ Created Account: ' + testAccount.Id);

// Step 2: Create Order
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

// Step 3: Call Flow Action (this is what the Flow calls)
System.debug('');
System.debug('📦 Calling Flow Action to add products...');

RCAPlaceTransactionFlowAction.FlowInput input = new RCAPlaceTransactionFlowAction.FlowInput();
input.orderId = newOrder.Id;

List<RCAPlaceTransactionFlowAction.FlowResult> results =
    RCAPlaceTransactionFlowAction.addAllProductsToOrder(new List<RCAPlaceTransactionFlowAction.FlowInput>{ input });

RCAPlaceTransactionFlowAction.FlowResult result = results[0];

if (result.success) {
    System.debug('✅ Flow Action completed successfully');
} else {
    System.debug('❌ Flow Action failed: ' + result.errorMessage);
}

// Step 4: Check Results
System.debug('');
System.debug('Checking results...');

List<OrderItem> orderItems = [
    SELECT Id, Product2.Name, Quantity, UnitPrice,
           ServiceDate, PeriodBoundary, BillingFrequency2
    FROM OrderItem
    WHERE OrderId = :newOrder.Id
];

System.debug('📦 Order Items created: ' + orderItems.size());
for (OrderItem oi : orderItems) {
    System.debug('   - ' + oi.Product2.Name);
    System.debug('     ServiceDate: ' + oi.ServiceDate);
    System.debug('     PeriodBoundary: ' + oi.PeriodBoundary);
    System.debug('     BillingFrequency2: ' + oi.BillingFrequency2);
}

System.debug('');
System.debug('========================================');
System.debug('Test Complete');
System.debug('========================================');
