/**
 * Test order creation with full error details
 */

System.debug('========================================');
System.debug('TESTING ORDER CREATION WITH FULL DETAILS');
System.debug('========================================');

try {
    // Build request exactly as UI does
    Map<String, Object> requestMap = new Map<String, Object>{
        'firstName' => 'TestDirect',
        'lastName' => 'Member',
        'email' => 'testdirect' + System.currentTimeMillis() + '@equinox.test',
        'phone' => '5551234567',
        'birthDate' => Date.newInstance(1990, 1, 1),
        'street' => '123 Madison Avenue',
        'street2' => '',
        'city' => 'New York',
        'state' => 'NY',
        'zipCode' => '10016',
        'cardholderName' => 'TestDirect Member',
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
    };

    String requestJson = JSON.serialize(requestMap);
    System.debug('Request JSON created, length: ' + requestJson.length());

    // Call the method
    System.debug('Calling createMembershipOrder...');
    MembershipOrderService.OrderResult result = MembershipOrderService.createMembershipOrder(requestJson);

    System.debug('');
    System.debug('========================================');
    System.debug('RESULT:');
    System.debug('  Success: ' + result.success);

    if (result.success) {
        System.debug('  ✅ Order ID: ' + result.orderId);
        System.debug('  ✅ Order Number: ' + result.orderNumber);
        System.debug('  ✅ Account ID: ' + result.accountId);
    } else {
        System.debug('  ❌ ERROR MESSAGE: ' + result.message);
    }
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('========================================');
    System.debug('❌❌❌ EXCEPTION CAUGHT IN TEST ❌❌❌');
    System.debug('Type: ' + e.getTypeName());
    System.debug('Message: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Cause: ' + e.getCause());
    System.debug('Stack Trace:');
    System.debug(e.getStackTraceString());
    System.debug('========================================');
}
