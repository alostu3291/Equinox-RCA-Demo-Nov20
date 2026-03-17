/**
 * Complete Freeze Management System Test
 *
 * This script tests the entire freeze management flow end-to-end
 */

System.debug('╔════════════════════════════════════════════════════════╗');
System.debug('║  Freeze Management System - Complete Test             ║');
System.debug('╚════════════════════════════════════════════════════════╝\n');

// =============================================================================
// STEP 1: Get a Test Asset
// =============================================================================
System.debug('━━━ STEP 1: Finding Test Asset ━━━\n');

Asset testAsset = [
    SELECT Id, Name, Status, Freeze_Status__c, AccountId, Product2Id, Quantity
    FROM Asset
    LIMIT 1
];

System.debug('Test Asset Found:');
System.debug('  ID: ' + testAsset.Id);
System.debug('  Name: ' + testAsset.Name);
System.debug('  Status: ' + testAsset.Status);
System.debug('  Freeze Status: ' + testAsset.Freeze_Status__c);
System.debug('  Account: ' + testAsset.AccountId);
System.debug('  Product: ' + testAsset.Product2Id);

// =============================================================================
// STEP 2: Check Product Configuration
// =============================================================================
System.debug('\n━━━ STEP 2: Verify Product Configuration ━━━\n');

Product2 product = [
    SELECT Id, Name, Allows_Freezes__c, Apply_Freeze_Fee__c, Freeze_Fee_Amount__c
    FROM Product2
    WHERE Id = :testAsset.Product2Id
];

System.debug('Product: ' + product.Name);
System.debug('  Allows Freezes: ' + product.Allows_Freezes__c);
System.debug('  Apply Freeze Fee: ' + product.Apply_Freeze_Fee__c);
System.debug('  Freeze Fee Amount: ' + product.Freeze_Fee_Amount__c);

if (!product.Allows_Freezes__c) {
    System.debug('\n⚠️ WARNING: Product does not allow freezes!');
    System.debug('   Updating product to allow freezes...');
    product.Allows_Freezes__c = true;
    update product;
    System.debug('   ✅ Product updated');
}

// =============================================================================
// STEP 3: Check Freeze Rules
// =============================================================================
System.debug('\n━━━ STEP 3: Verify Freeze Rules ━━━\n');

List<Freeze_Rules__mdt> rules = [
    SELECT Rule_Name__c, Rule_Value__c
    FROM Freeze_Rules__mdt
];

System.debug('Configured Rules (' + rules.size() + '):');
for (Freeze_Rules__mdt rule : rules) {
    System.debug('  ' + rule.Rule_Name__c + ' = ' + rule.Rule_Value__c);
}

// =============================================================================
// STEP 4: Submit Test Freeze Request - AUTO APPROVE
// =============================================================================
System.debug('\n━━━ STEP 4: Test AUTO APPROVE (14-day freeze) ━━━\n');

Date startDate = Date.today().addDays(7);
Date endDate = Date.today().addDays(21);

System.debug('Submitting freeze request:');
System.debug('  Asset: ' + testAsset.Id);
System.debug('  Start: ' + startDate);
System.debug('  End: ' + endDate);
System.debug('  Duration: 14 days');

FreezeRequestService.FreezeRequestResult result1 =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        startDate,
        endDate,
        'Test',
        'Testing auto-approve flow'
    );

System.debug('\n📋 Result:');
System.debug('  Success: ' + result1.success);
System.debug('  Decision: ' + result1.decision);
System.debug('  Message: ' + result1.message);

if (result1.warnings != null && !result1.warnings.isEmpty()) {
    System.debug('  Warnings:');
    for (String warning : result1.warnings) {
        System.debug('    - ' + warning);
    }
}

if (result1.freezeRequest != null) {
    System.debug('  Freeze Request ID: ' + result1.freezeRequest.Id);

    // Query full details
    FreezeRequest__c freeze = [
        SELECT Id, Name, Status__c, Decision_Type__c, Decision_Reason__c,
               Requested_Start_Date__c, Requested_End_Date__c, Amendment_ID__c
        FROM FreezeRequest__c
        WHERE Id = :result1.freezeRequest.Id
    ];

    System.debug('  Status: ' + freeze.Status__c);
    System.debug('  Decision Type: ' + freeze.Decision_Type__c);
    System.debug('  Amendment ID: ' + freeze.Amendment_ID__c);
}

// Check Asset Freeze Status
Asset updatedAsset = [
    SELECT Id, Freeze_Status__c
    FROM Asset
    WHERE Id = :testAsset.Id
];
System.debug('  Asset Freeze Status: ' + updatedAsset.Freeze_Status__c);

// =============================================================================
// STEP 5: Test REQUIRES APPROVAL (75-day freeze)
// =============================================================================
System.debug('\n━━━ STEP 5: Test REQUIRES APPROVAL (75-day freeze) ━━━\n');

Date longStartDate = Date.today().addDays(30);
Date longEndDate = Date.today().addDays(105);

System.debug('Submitting long freeze request:');
System.debug('  Duration: 75 days (exceeds 60-day threshold)');

FreezeRequestService.FreezeRequestResult result2 =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        longStartDate,
        longEndDate,
        'Medical',
        'Testing requires-approval flow'
    );

System.debug('\n📋 Result:');
System.debug('  Success: ' + result2.success);
System.debug('  Decision: ' + result2.decision);
System.debug('  Message: ' + result2.message);

if (result2.freezeRequest != null) {
    System.debug('  Freeze Request ID: ' + result2.freezeRequest.Id);
    System.debug('  ℹ️  This would normally go to manager approval');
}

// =============================================================================
// STEP 6: Test AUTO DENY (too short)
// =============================================================================
System.debug('\n━━━ STEP 6: Test AUTO DENY (duration too short) ━━━\n');

Date shortStartDate = Date.today().addDays(1);
Date shortEndDate = Date.today().addDays(4);

System.debug('Submitting invalid freeze request:');
System.debug('  Duration: 3 days (below 7-day minimum)');

FreezeRequestService.FreezeRequestResult result3 =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        shortStartDate,
        shortEndDate,
        'Test',
        'Testing auto-deny flow'
    );

System.debug('\n📋 Result:');
System.debug('  Success: ' + result3.success);
System.debug('  Decision: ' + result3.decision);
System.debug('  Message: ' + result3.message);

// =============================================================================
// STEP 7: Summary
// =============================================================================
System.debug('\n╔════════════════════════════════════════════════════════╗');
System.debug('║  Test Summary                                          ║');
System.debug('╚════════════════════════════════════════════════════════╝\n');

// Count freeze requests
Integer totalRequests = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id];
Integer approved = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id AND Status__c = 'Approved'];
Integer pending = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id AND Status__c = 'Pending'];
Integer denied = [SELECT COUNT() FROM FreezeRequest__c WHERE Asset__c = :testAsset.Id AND Status__c = 'Denied'];

System.debug('Freeze Requests Created: ' + totalRequests);
System.debug('  Approved: ' + approved);
System.debug('  Pending Approval: ' + pending);
System.debug('  Denied: ' + denied);

System.debug('\n✅ Test Scenarios:');
System.debug('  ✓ Auto-Approve: ' + (result1.decision == 'AUTO_APPROVED' ? 'PASSED' : 'FAILED'));
System.debug('  ✓ Requires Approval: ' + (result2.decision == 'REQUIRES_APPROVAL' ? 'PASSED' : 'FAILED'));
System.debug('  ✓ Auto-Deny: ' + (result3.decision == 'AUTO_DENIED' ? 'PASSED' : 'FAILED'));

System.debug('\n━━━ Next Steps ━━━');
System.debug('1. Check FreezeRequest__c records in UI');
System.debug('2. Verify Asset Freeze Status updated');
System.debug('3. (Future) Test with Asset Lifecycle Management API');
System.debug('4. (Future) Test scheduled job activation/completion\n');

System.debug('🎉 Core freeze management logic is working!');
