/**
 * Simplest possible test - just create a FreezeRequest directly with DML
 */

System.debug('=== SIMPLE FREEZE TEST ===');

try {
    // Step 1: Create FreezeRequest directly
    FreezeRequest__c freezeReq = new FreezeRequest__c(
        Asset__c = '02iKZ000000dJuUYAU',
        Account__c = '001KZ00000LZUJfYAP',
        Status__c = 'Approved',
        Requested_Start_Date__c = Date.today().addDays(7),
        Requested_End_Date__c = Date.today().addDays(37),
        Reason_Category__c = 'Personal',
        Reason_Notes__c = 'Simple test',
        Decision_Type__c = 'AUTO_APPROVE',
        Decision_Reason__c = 'Testing'
    );

    insert freezeReq;
    System.debug('✅ FreezeRequest created: ' + freezeReq.Id);

    // Step 2: Call the amendment service
    FreezeAmendmentQuoteService.AmendmentResult result =
        FreezeAmendmentQuoteService.createFreezeAmendmentQuote(freezeReq);

    if (result.success) {
        System.debug('✅ Amendment Quote created: ' + result.quoteId);
    } else {
        System.debug('❌ Amendment failed: ' + result.message);
    }

} catch (Exception e) {
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Stack: ' + e.getStackTraceString());
}

System.debug('=== TEST COMPLETE ===');
