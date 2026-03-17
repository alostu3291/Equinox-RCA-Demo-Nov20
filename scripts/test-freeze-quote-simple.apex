/**
 * Simplified Freeze Quote Test - uses existing freeze request
 */

System.debug('═══════════════════════════════════════');
System.debug('FREEZE QUOTE AMENDMENT TEST');
System.debug('═══════════════════════════════════════\n');

// Find an existing approved freeze request
List<FreezeRequest__c> freezeRequests = [
    SELECT Id, Name, Status__c, Asset__c, Account__c,
           Requested_Start_Date__c, Requested_End_Date__c
    FROM FreezeRequest__c
    WHERE Status__c = 'Approved'
    LIMIT 1
];

if (freezeRequests.isEmpty()) {
    System.debug('❌ No approved freeze requests found.');
    System.debug('Run test-freeze-minimal.apex first to create one.');
} else {
    FreezeRequest__c freezeRequest = freezeRequests[0];
    
    System.debug('Using FreezeRequest: ' + freezeRequest.Id);
    System.debug('  Name: ' + freezeRequest.Name);
    System.debug('  Status: ' + freezeRequest.Status__c);
    System.debug('  Start: ' + freezeRequest.Requested_Start_Date__c);
    System.debug('  End: ' + freezeRequest.Requested_End_Date__c);
    System.debug('');
    
    // Create freeze amendment Quote
    System.debug('Creating freeze amendment Quote...');
    FreezeAmendmentQuoteService.AmendmentResult result =
        FreezeAmendmentQuoteService.createFreezeAmendmentQuote(freezeRequest);
    
    System.debug('');
    System.debug('═══════════════════════════════════════');
    System.debug('RESULT:');
    System.debug('═══════════════════════════════════════');
    System.debug('Success: ' + result.success);
    System.debug('Message: ' + result.message);
    
    if (result.success) {
        System.debug('Quote ID: ' + result.quoteId);
        System.debug('QuoteAction ID: ' + result.quoteActionId);
        System.debug('QuoteLineItem ID: ' + result.quoteLineItemId);
        
        System.debug('');
        System.debug('✅ Freeze amendment Quote created successfully!');
        System.debug('');
        System.debug('NEXT STEPS:');
        System.debug('1. Quote is ready for conversion to Order');
        System.debug('2. Order will create Asset State Periods');
        System.debug('3. Asset State Periods set quantity=0 during freeze');
    } else {
        System.debug('');
        System.debug('❌ ERROR: ' + result.error);
    }
}

System.debug('');
System.debug('═══════════════════════════════════════');
