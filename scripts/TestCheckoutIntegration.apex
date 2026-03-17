/**
 * Test the complete checkout flow integration
 * This simulates what happens when a user completes checkout in the UI
 *
 * Usage: sf apex run -f scripts/TestCheckoutIntegration.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Checkout → Order → Add Products');
System.debug('========================================');

// Build checkout request (simulating UI form submission)
String requestJson = JSON.serialize(new Map<String, Object>{
    'firstName' => 'Integration',
    'lastName' => 'Test',
    'email' => 'integration.test@equinox.test',
    'phone' => '(555) 999-8888',
    'birthDate' => '1985-06-15',
    'street' => '456 Test Avenue',
    'street2' => 'Suite 200',
    'city' => 'New York',
    'state' => 'NY',
    'zipCode' => '10001',
    'cardholderName' => 'Integration Test',
    'cardNumber' => '4111111111111111',
    'expirationDate' => '12/29',
    'cvv' => '456',
    'tierName' => 'Select',
    'homeClub' => 'Madison Square',
    'monthlyPrice' => 210,
    'initiationFee' => 500,
    'addOns' => new List<Map<String, Object>>{
        new Map<String, Object>{'id' => 'family', 'name' => 'Family Add-on', 'price' => 50},
        new Map<String, Object>{'id' => 'digital', 'name' => 'Digital Access', 'price' => 29}
    },
    'promoCode' => '',
    'totalMonthly' => 289,
    'totalDueToday' => 789
});

System.debug('');
System.debug('📦 Checkout Request:');
System.debug('   Tier: Select');
System.debug('   Initiation Fee: $500');
System.debug('   Add-ons: Family, Digital');
System.debug('');

// Call the same method the UI calls
System.debug('🚀 Calling createMembershipOrder()...');
MembershipOrderService.OrderResult result = MembershipOrderService.createMembershipOrder(requestJson);

System.debug('');
if (result.success) {
    System.debug('✅ ORDER CREATION SUCCESS!');
    System.debug('   Order Number: ' + result.orderNumber);
    System.debug('   Order ID: ' + result.orderId);
    System.debug('   Account ID: ' + result.accountId);
    System.debug('');

    // Query OrderItems to verify products were added correctly
    List<OrderItem> items = [
        SELECT Id, Product2.Name, Product2.ProductCode, Quantity, UnitPrice,
               ServiceDate, BillingFrequency2, PeriodBoundary
        FROM OrderItem
        WHERE OrderId = :result.orderId
        ORDER BY Product2.Name
    ];

    System.debug('📦 Order Products: ' + items.size());
    System.debug('');
    for (OrderItem item : items) {
        System.debug('   ✓ ' + item.Product2.Name);
        System.debug('     Code: ' + item.Product2.ProductCode);
        System.debug('     Quantity: ' + item.Quantity + ' (always 1) ✅');
        System.debug('     Price: $' + item.UnitPrice);
        if (item.ServiceDate != null) {
            System.debug('     ServiceDate: ' + item.ServiceDate);
            System.debug('     BillingFrequency: ' + item.BillingFrequency2 + ' ✅');
            System.debug('     PeriodBoundary: ' + item.PeriodBoundary + ' ✅');
        }
        System.debug('');
    }

    // Verify expectations
    Boolean hasSelect = false;
    Boolean hasInitiation = false;
    Boolean hasFamily = false;
    Boolean hasDigital = false;
    Boolean allQuantitiesAreOne = true;
    Boolean allSubscriptionsHaveFields = true;

    for (OrderItem item : items) {
        if (item.Product2.ProductCode.contains('SELECT')) hasSelect = true;
        if (item.Product2.ProductCode.contains('INIT')) hasInitiation = true;
        if (item.Product2.ProductCode.contains('FAMILY')) hasFamily = true;
        if (item.Product2.ProductCode.contains('DIGITAL')) hasDigital = true;

        if (item.Quantity != 1) allQuantitiesAreOne = false;

        if (item.ServiceDate != null &&
            (item.BillingFrequency2 == null || item.PeriodBoundary == null)) {
            allSubscriptionsHaveFields = false;
        }
    }

    System.debug('========================================');
    System.debug('✅ VERIFICATION:');
    System.debug('   Select Membership: ' + (hasSelect ? '✅' : '❌'));
    System.debug('   Initiation Fee: ' + (hasInitiation ? '✅' : '❌'));
    System.debug('   Family Add-on: ' + (hasFamily ? '✅' : '❌'));
    System.debug('   Digital Access: ' + (hasDigital ? '✅' : '❌'));
    System.debug('   All Quantities = 1: ' + (allQuantitiesAreOne ? '✅' : '❌'));
    System.debug('   Subscription Fields Set: ' + (allSubscriptionsHaveFields ? '✅' : '❌'));
    System.debug('========================================');

} else {
    System.debug('❌ ORDER CREATION FAILED');
    System.debug('   Error: ' + result.message);
}

System.debug('');
System.debug('========================================');
System.debug('Test Complete');
System.debug('========================================');
