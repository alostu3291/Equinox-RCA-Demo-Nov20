/**
 * Test the same flow as the UI to see actual error
 */

// Build the same request the UI would send
String requestJson = JSON.serialize(new Map<String, Object>{
    'firstName' => 'Test',
    'lastName' => 'Member',
    'email' => 'testmember' + System.currentTimeMillis() + '@equinox.test',
    'phone' => '(555) 123-4567',
    'birthDate' => '1990-01-01',
    'street' => '123 Madison Avenue',
    'street2' => '',
    'city' => 'New York',
    'state' => 'NY',
    'zipCode' => '10016',
    'cardholderName' => 'Test Member',
    'cardNumber' => '4111111111111111',
    'expirationDate' => '12/28',
    'cvv' => '123',
    'tierName' => 'All Access',
    'homeClub' => 'Madison Square',
    'monthlyPrice' => 295.00,
    'initiationFee' => 500.00,
    'addOns' => new List<Object>(),
    'promoCode' => '',
    'totalMonthly' => 295.00,
    'totalDueToday' => 795.00
});

System.debug('========================================');
System.debug('Testing UI Order Flow');
System.debug('========================================');
System.debug('Request: ' + requestJson);

try {
    MembershipOrderService.OrderResult result = MembershipOrderService.createMembershipOrder(requestJson);

    System.debug('');
    System.debug('========================================');
    if (result.success) {
        System.debug('✅ SUCCESS!');
        System.debug('Order ID: ' + result.orderId);
        System.debug('Order Number: ' + result.orderNumber);
        System.debug('Account ID: ' + result.accountId);
        System.debug('Message: ' + result.message);
    } else {
        System.debug('❌ FAILED');
        System.debug('Message: ' + result.message);
    }
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('========================================');
    System.debug('❌ EXCEPTION CAUGHT');
    System.debug('Message: ' + e.getMessage());
    System.debug('Type: ' + e.getTypeName());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack: ' + e.getStackTraceString());
    System.debug('========================================');
}
