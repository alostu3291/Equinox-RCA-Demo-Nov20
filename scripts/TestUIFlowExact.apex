/**
 * Test exact UI flow with All Access tier
 */

System.debug('========================================');
System.debug('Testing Exact UI Flow');
System.debug('========================================');

// Simulate exact UI request
Map<String, Object> requestMap = new Map<String, Object>{
    'firstName' => 'TestUI',
    'lastName' => 'Member',
    'email' => 'testui' + System.currentTimeMillis() + '@equinox.test',
    'phone' => '5551234567',
    'birthDate' => Date.newInstance(1990, 1, 1),
    'street' => '123 Madison Avenue',
    'street2' => '',
    'city' => 'New York',
    'state' => 'NY',
    'zipCode' => '10016',
    'cardholderName' => 'TestUI Member',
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
System.debug('Request JSON length: ' + requestJson.length());

try {
    // Call the same method the UI calls
    MembershipOrderService.OrderResult result = MembershipOrderService.createMembershipOrder(requestJson);

    System.debug('');
    System.debug('========================================');
    System.debug('RESULT:');
    System.debug('  Success: ' + result.success);

    if (result.success) {
        System.debug('  ✅ Order ID: ' + result.orderId);
        System.debug('  ✅ Order Number: ' + result.orderNumber);
        System.debug('  ✅ Account ID: ' + result.accountId);
        System.debug('  ✅ Transaction ID: ' + result.transactionId);
        System.debug('  ✅ Message: ' + result.message);
    } else {
        System.debug('  ❌ Message: ' + result.message);
    }
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('========================================');
    System.debug('❌ EXCEPTION CAUGHT');
    System.debug('Type: ' + e.getTypeName());
    System.debug('Message: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Cause: ' + e.getCause());
    System.debug('Stack Trace:');
    System.debug(e.getStackTraceString());
    System.debug('========================================');
}
