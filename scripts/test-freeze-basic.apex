/**
 * Basic Freeze Management Test
 * Tests core eligibility and decision logic
 */

System.debug('╔════════════════════════════════════════════════════════╗');
System.debug('║  Freeze Management - Basic Test                        ║');
System.debug('╚════════════════════════════════════════════════════════╝\n');

// Get a test asset
Asset testAsset = [SELECT Id, Name, AccountId, Product2Id FROM Asset LIMIT 1];
System.debug('Test Asset: ' + testAsset.Name + ' (' + testAsset.Id + ')\n');

// =============================================================================
// TEST 1: AUTO APPROVE (14-day freeze)
// =============================================================================
System.debug('━━━ TEST 1: AUTO APPROVE (14-day freeze) ━━━\n');

FreezeRequestService.FreezeRequestResult result1 =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        Date.today().addDays(7),
        Date.today().addDays(21),
        'Test',
        'Testing 14-day freeze'
    );

System.debug('✅ Result 1:');
System.debug('  Success: ' + result1.success);
System.debug('  Decision: ' + result1.decision);
System.debug('  Message: ' + result1.message);

if (result1.freezeRequest != null) {
    System.debug('  FreezeRequest ID: ' + result1.freezeRequest.Id);

    FreezeRequest__c fr1 = [
        SELECT Status__c, Decision_Type__c
        FROM FreezeRequest__c
        WHERE Id = :result1.freezeRequest.Id
    ];
    System.debug('  Status: ' + fr1.Status__c);
    System.debug('  Decision Type: ' + fr1.Decision_Type__c);
}

// =============================================================================
// TEST 2: REQUIRES APPROVAL (75-day freeze)
// =============================================================================
System.debug('\n━━━ TEST 2: REQUIRES APPROVAL (75-day freeze) ━━━\n');

FreezeRequestService.FreezeRequestResult result2 =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        Date.today().addDays(30),
        Date.today().addDays(105),
        'Medical',
        'Testing 75-day freeze'
    );

System.debug('✅ Result 2:');
System.debug('  Success: ' + result2.success);
System.debug('  Decision: ' + result2.decision);
System.debug('  Message: ' + result2.message);

if (result2.freezeRequest != null) {
    System.debug('  FreezeRequest ID: ' + result2.freezeRequest.Id);
}

// =============================================================================
// TEST 3: AUTO DENY (too short)
// =============================================================================
System.debug('\n━━━ TEST 3: AUTO DENY (3-day freeze - too short) ━━━\n');

FreezeRequestService.FreezeRequestResult result3 =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        Date.today().addDays(1),
        Date.today().addDays(4),
        'Test',
        'Testing 3-day freeze'
    );

System.debug('✅ Result 3:');
System.debug('  Success: ' + result3.success);
System.debug('  Decision: ' + result3.decision);
System.debug('  Message: ' + result3.message);

// =============================================================================
// SUMMARY
// =============================================================================
System.debug('\n╔════════════════════════════════════════════════════════╗');
System.debug('║  Test Results                                          ║');
System.debug('╚════════════════════════════════════════════════════════╝\n');

Integer total = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id];
Integer approved = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id AND Status__c = 'Approved'];
Integer pending = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id AND Status__c = 'Pending'];
Integer denied = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id AND Status__c = 'Denied'];

System.debug('Freeze Requests: ' + total);
System.debug('  Approved: ' + approved);
System.debug('  Pending: ' + pending);
System.debug('  Denied: ' + denied);

Boolean test1Pass = result1.decision == 'AUTO_APPROVED';
Boolean test2Pass = result2.decision == 'REQUIRES_APPROVAL';
Boolean test3Pass = result3.decision == 'AUTO_DENIED';

System.debug('\nTest Results:');
System.debug('  TEST 1 (Auto Approve): ' + (test1Pass ? '✅ PASSED' : '❌ FAILED'));
System.debug('  TEST 2 (Needs Approval): ' + (test2Pass ? '✅ PASSED' : '❌ FAILED'));
System.debug('  TEST 3 (Auto Deny): ' + (test3Pass ? '✅ PASSED' : '❌ FAILED'));

if (test1Pass && test2Pass && test3Pass) {
    System.debug('\n🎉 All tests PASSED! Core freeze logic is working!');
} else {
    System.debug('\n⚠️ Some tests failed. Check logic above.');
}

System.debug('\n━━━ View Results in UI ━━━');
System.debug('Setup → Object Manager → Freeze Request');
System.debug('Or go to: /lightning/o/FreezeRequest__c/list\n');
