/**
 * Minimal Freeze Test - Just tests the API works
 */

System.debug('=== Freeze Management Test ===\n');

// Get a test asset
Asset testAsset = [SELECT Id, Name FROM Asset LIMIT 1];
System.debug('Testing with Asset: ' + testAsset.Name);
System.debug('Asset ID: ' + testAsset.Id + '\n');

// Test 1: 14-day freeze (should auto-approve)
System.debug('TEST 1: Submitting 14-day freeze...');
try {
    FreezeRequestService.FreezeRequestResult result =
        FreezeRequestService.submitFreezeRequest(
            testAsset.Id,
            Date.today().addDays(7),
            Date.today().addDays(21),
            'Personal',
            'Testing freeze system'
        );

    System.debug('✅ SUCCESS!');
    System.debug('  Decision: ' + result.decision);
    System.debug('  Message: ' + result.message);

    if (result.freezeRequest != null) {
        System.debug('  FreezeRequest Created: ' + result.freezeRequest.Id);
    }

} catch (Exception e) {
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Stack: ' + e.getStackTraceString());
}

// Test 2: 75-day freeze (should need approval)
System.debug('\nTEST 2: Submitting 75-day freeze...');
try {
    FreezeRequestService.FreezeRequestResult result =
        FreezeRequestService.submitFreezeRequest(
            testAsset.Id,
            Date.today().addDays(30),
            Date.today().addDays(105),
            'Personal',
            'Long freeze test'
        );

    System.debug('✅ SUCCESS!');
    System.debug('  Decision: ' + result.decision);
    System.debug('  Message: ' + result.message);

} catch (Exception e) {
    System.debug('❌ ERROR: ' + e.getMessage());
}

// Test 3: 3-day freeze (should deny)
System.debug('\nTEST 3: Submitting 3-day freeze (too short)...');
try {
    FreezeRequestService.FreezeRequestResult result =
        FreezeRequestService.submitFreezeRequest(
            testAsset.Id,
            Date.today().addDays(1),
            Date.today().addDays(4),
            'Personal',
            'Too short'
        );

    System.debug('✅ SUCCESS!');
    System.debug('  Decision: ' + result.decision);
    System.debug('  Message: ' + result.message);

} catch (Exception e) {
    System.debug('❌ ERROR: ' + e.getMessage());
}

System.debug('\n=== Test Complete ===');
System.debug('Check FreezeRequest__c object for created records');
