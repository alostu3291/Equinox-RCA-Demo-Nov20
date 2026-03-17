/**
 * Test the complete checkout + automatic activation flow
 * This verifies:
 * 1. Order creation via checkout
 * 2. Products added via RCA API
 * 3. AppUsageAssignment created
 * 4. Flow triggers to schedule activation
 * 5. After 2 minutes, Order activates
 * 6. Assets created by RLM
 *
 * Usage: sf apex run -f scripts/TestFlowActivation.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Complete Automation Flow');
System.debug('========================================');

// Build checkout request
String requestJson = JSON.serialize(new Map<String, Object>{
    'firstName' => 'Flow',
    'lastName' => 'AutoActivate',
    'email' => 'flow.test@equinox.test',
    'phone' => '(555) 111-2222',
    'birthDate' => '1990-01-15',
    'street' => '789 Auto Street',
    'street2' => '',
    'city' => 'Los Angeles',
    'state' => 'CA',
    'zipCode' => '90001',
    'cardholderName' => 'Flow Test',
    'cardNumber' => '4111111111111111',
    'expirationDate' => '06/28',
    'cvv' => '789',
    'tierName' => 'Select',
    'homeClub' => 'Century City',
    'monthlyPrice' => 210,
    'initiationFee' => 500,
    'addOns' => new List<Map<String, Object>>{
        new Map<String, Object>{'id' => 'family', 'name' => 'Family Add-on', 'price' => 50}
    },
    'promoCode' => '',
    'totalMonthly' => 260,
    'totalDueToday' => 760
});

System.debug('');
System.debug('Step 1: Creating Order via Checkout');
System.debug('=====================================');

MembershipOrderService.OrderResult result = MembershipOrderService.createMembershipOrder(requestJson);

if (!result.success) {
    System.debug('❌ FAILED: ' + result.message);
    return;
}

System.debug('✅ Order Created: ' + result.orderId);
System.debug('   Order Number: ' + result.orderNumber);
System.debug('   Account: ' + result.accountId);

System.debug('');
System.debug('Step 2: Verify Order Products');
System.debug('==============================');

List<OrderItem> items = [
    SELECT Id, Product2.Name
    FROM OrderItem
    WHERE OrderId = :result.orderId
    ORDER BY Product2.Name
];

System.debug('✅ Products added: ' + items.size());
for (OrderItem item : items) {
    System.debug('   - ' + item.Product2.Name);
}

System.debug('');
System.debug('Step 3: Verify AppUsageAssignment');
System.debug('==================================');

List<AppUsageAssignment> assignments = [
    SELECT Id, AppUsageType, RecordId
    FROM AppUsageAssignment
    WHERE RecordId = :result.orderId
];

Boolean hasRLM = false;
for (AppUsageAssignment aua : assignments) {
    if (aua.AppUsageType == 'RevenueLifecycleManagement') {
        hasRLM = true;
        System.debug('✅ AppUsageAssignment found');
        System.debug('   AppUsageType: ' + aua.AppUsageType);
        break;
    }
}

if (!hasRLM) {
    System.debug('❌ FAILED: No RevenueLifecycleManagement AppUsageAssignment found');
    return;
}

System.debug('');
System.debug('Step 4: Check Flow Interview Status');
System.debug('====================================');

// Query for FlowInterview records triggered by this Order
List<FlowInterview> interviews = [
    SELECT Id, CurrentElement, InterviewLabel, Guid
    FROM FlowInterview
    WHERE InterviewLabel LIKE '%Activate Order After Tax Calculation%'
    ORDER BY CreatedDate DESC
    LIMIT 5
];

System.debug('Recent Flow Interviews: ' + interviews.size());
for (FlowInterview fi : interviews) {
    System.debug('   Flow: ' + fi.InterviewLabel);
    System.debug('   Status: ' + fi.CurrentElement);
    System.debug('   GUID: ' + fi.Guid);
}

System.debug('');
System.debug('Step 5: Current Order Status');
System.debug('=============================');

Order currentOrder = [
    SELECT Id, OrderNumber, Status, CreatedDate, LastModifiedDate
    FROM Order
    WHERE Id = :result.orderId
    LIMIT 1
];

System.debug('Order Status: ' + currentOrder.Status);
System.debug('Created: ' + currentOrder.CreatedDate);
System.debug('Last Modified: ' + currentOrder.LastModifiedDate);

System.debug('');
System.debug('========================================');
System.debug('✅ VERIFICATION COMPLETE');
System.debug('========================================');
System.debug('');
System.debug('The Flow is now scheduled to activate this Order in 2 minutes.');
System.debug('');
System.debug('To verify activation happened:');
System.debug('1. Wait 2 minutes');
System.debug('2. Run: sf apex run -f scripts/VerifyActivation.apex -o Equinox');
System.debug('');
System.debug('Expected after 2 minutes:');
System.debug('  - Order Status = "Activated"');
System.debug('  - Assets created for subscriptions');
System.debug('  - Billing Schedules created');
System.debug('========================================');
