/**
 * Demo script to test freeze management flow
 *
 * This script demonstrates:
 * 1. Submitting a freeze request
 * 2. Auto-approval flow
 * 3. Requires-approval flow
 * 4. Auto-denial flow
 */

// ========================================
// SETUP: Get an active asset (membership)
// ========================================
Asset membership = [
    SELECT Id, Name, AccountId, Status
    FROM Asset
    WHERE Status = 'Active'
    LIMIT 1
];

System.debug('Testing with Asset: ' + membership.Name + ' (' + membership.Id + ')');

// ========================================
// SCENARIO 1: Auto-Approved Freeze (14 days, first freeze)
// ========================================
System.debug('\n=== SCENARIO 1: AUTO-APPROVED FREEZE ===');

FreezeRequestService.FreezeRequestResult result1 = FreezeRequestService.submitFreezeRequest(
    membership.Id,
    Date.today().addDays(7),  // Start 1 week from now
    Date.today().addDays(21), // End 3 weeks from now (14 day freeze)
    'Travel',
    'Going on vacation'
);

System.debug('Success: ' + result1.success);
System.debug('Decision: ' + result1.decision);
System.debug('Message: ' + result1.message);
System.debug('Warnings: ' + result1.warnings);
System.debug('Freeze Request ID: ' + result1.freezeRequest.Id);

// Check asset status
Asset updatedAsset1 = [SELECT Id, Status FROM Asset WHERE Id = :membership.Id];
System.debug('Asset Status: ' + updatedAsset1.Status);
// Expected: Freeze_Pending (because start date is in future)

// ========================================
// SCENARIO 2: Requires Approval (75 days, exceeds threshold)
// ========================================
System.debug('\n=== SCENARIO 2: REQUIRES APPROVAL ===');

FreezeRequestService.FreezeRequestResult result2 = FreezeRequestService.submitFreezeRequest(
    membership.Id,
    Date.today().addDays(30), // Start 30 days from now
    Date.today().addDays(105), // 75 day freeze (exceeds 60 day threshold)
    'Medical',
    'Surgery recovery'
);

System.debug('Success: ' + result2.success);
System.debug('Decision: ' + result2.decision);
System.debug('Message: ' + result2.message);
System.debug('Warnings: ' + result2.warnings);
// Expected: REQUIRES_APPROVAL

// ========================================
// SCENARIO 3: Auto-Denied (duration too short)
// ========================================
System.debug('\n=== SCENARIO 3: AUTO-DENIED ===');

FreezeRequestService.FreezeRequestResult result3 = FreezeRequestService.submitFreezeRequest(
    membership.Id,
    Date.today().addDays(1),
    Date.today().addDays(4), // Only 3 days (below 7 day minimum)
    'Personal',
    'Short break'
);

System.debug('Success: ' + result3.success);
System.debug('Decision: ' + result3.decision);
System.debug('Message: ' + result3.message);
// Expected: AUTO_DENIED - "Freeze duration must be at least 7 days"

// ========================================
// SCENARIO 4: Immediate Freeze (starts today)
// ========================================
System.debug('\n=== SCENARIO 4: IMMEDIATE FREEZE ===');

FreezeRequestService.FreezeRequestResult result4 = FreezeRequestService.submitFreezeRequest(
    membership.Id,
    Date.today(),              // Start today
    Date.today().addDays(10),  // 10 day freeze
    'Financial',
    'Need to pause billing'
);

System.debug('Success: ' + result4.success);
System.debug('Decision: ' + result4.decision);
System.debug('Message: ' + result4.message);
System.debug('Freeze Request ID: ' + result4.freezeRequest.Id);

// Check asset status - should be Frozen immediately
Asset updatedAsset4 = [SELECT Id, Status FROM Asset WHERE Id = :membership.Id];
System.debug('Asset Status: ' + updatedAsset4.Status);
// Expected: Frozen (because start date is today)

// Check if amendment was created
FreezeRequest__c freeze4 = [
    SELECT Id, Amendment_ID__c, Status__c
    FROM FreezeRequest__c
    WHERE Id = :result4.freezeRequest.Id
];
System.debug('Amendment ID: ' + freeze4.Amendment_ID__c);
System.debug('Freeze Status: ' + freeze4.Status__c);

// ========================================
// SCENARIO 5: Cancel an approved freeze
// ========================================
System.debug('\n=== SCENARIO 5: CANCEL APPROVED FREEZE ===');

if (result1.success && result1.decision == 'AUTO_APPROVED') {
    FreezeRequestService.cancelFreezeRequest(result1.freezeRequest.Id);
    System.debug('Freeze cancelled successfully');

    // Check status
    FreezeRequest__c cancelledFreeze = [
        SELECT Status__c
        FROM FreezeRequest__c
        WHERE Id = :result1.freezeRequest.Id
    ];
    System.debug('Cancelled Freeze Status: ' + cancelledFreeze.Status__c);
    // Expected: Cancelled
}

// ========================================
// SCENARIO 6: Approve a pending freeze (manual)
// ========================================
System.debug('\n=== SCENARIO 6: MANUAL APPROVAL ===');

if (result2.success && result2.decision == 'REQUIRES_APPROVAL') {
    FreezeRequestService.approveFreezeRequest(result2.freezeRequest.Id);
    System.debug('Freeze approved successfully');

    // Check status
    FreezeRequest__c approvedFreeze = [
        SELECT Status__c
        FROM FreezeRequest__c
        WHERE Id = :result2.freezeRequest.Id
    ];
    System.debug('Approved Freeze Status: ' + approvedFreeze.Status__c);
    // Expected: Approved
}

// ========================================
// SUMMARY
// ========================================
System.debug('\n=== SUMMARY ===');
List<FreezeRequest__c> allFreezes = [
    SELECT Id, Status__c, Decision_Type__c, Decision_Reason__c,
           Requested_Start_Date__c, Requested_End_Date__c
    FROM FreezeRequest__c
    WHERE Asset__c = :membership.Id
    ORDER BY CreatedDate DESC
];

for (FreezeRequest__c fr : allFreezes) {
    System.debug('Freeze ' + fr.Id + ': ' + fr.Status__c + ' (' + fr.Decision_Type__c + ')');
}

System.debug('\nTest Complete!');
