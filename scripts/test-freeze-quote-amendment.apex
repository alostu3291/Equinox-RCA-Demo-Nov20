/**
 * Test Freeze Quote Amendment Creation
 *
 * Tests the DML-based Quote → Order amendment approach for freezes
 */

System.debug('═══════════════════════════════════════');
System.debug('FREEZE QUOTE AMENDMENT TEST');
System.debug('═══════════════════════════════════════\n');

// Get test asset
Asset testAsset = [
    SELECT Id, Name, AccountId, Product2Id, Quantity, Status
    FROM Asset
    LIMIT 1
];

System.debug('Test Asset: ' + testAsset.Name);
System.debug('  ID: ' + testAsset.Id);
System.debug('  Account: ' + testAsset.AccountId);
System.debug('  Product: ' + testAsset.Product2Id);
System.debug('  Quantity: ' + testAsset.Quantity);
System.debug('');

// Create a freeze request
System.debug('Creating freeze request...');
FreezeRequest__c freezeRequest = new FreezeRequest__c(
    Asset__c = testAsset.Id,
    Account__c = testAsset.AccountId,
    Status__c = 'Approved',
    Requested_Start_Date__c = Date.today().addDays(7),
    Requested_End_Date__c = Date.today().addDays(21),
    Reason_Category__c = 'Personal',
    Reason_Notes__c = 'Testing Quote amendment approach',
    Decision_Type__c = 'AUTO_APPROVE'
);
insert freezeRequest;

System.debug('✅ FreezeRequest created: ' + freezeRequest.Id);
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
System.debug('Quote ID: ' + result.quoteId);
System.debug('QuoteAction ID: ' + result.quoteActionId);
System.debug('QuoteLineItem ID: ' + result.quoteLineItemId);

if (result.success) {
    System.debug('');
    System.debug('═══════════════════════════════════════');
    System.debug('QUOTE DETAILS:');
    System.debug('═══════════════════════════════════════');

    // Query the created Quote
    Quote quote = [
        SELECT Id, Name, Status, OpportunityId
        FROM Quote
        WHERE Id = :result.quoteId
    ];

    System.debug('Quote Name: ' + quote.Name);
    System.debug('Status: ' + quote.Status);
    System.debug('Opportunity: ' + quote.OpportunityId);

    // Query QuoteAction
    QuoteAction qa = [
        SELECT Id, Type, SourceAssetId
        FROM QuoteAction
        WHERE Id = :result.quoteActionId
    ];

    System.debug('');
    System.debug('QuoteAction Type: ' + qa.Type);
    System.debug('Source Asset: ' + qa.SourceAssetId);

    // Query QuoteLineItem
    QuoteLineItem qli = [
        SELECT Id, Product2.Name, Quantity, UnitPrice, ServiceDate
        FROM QuoteLineItem
        WHERE Id = :result.quoteLineItemId
    ];

    System.debug('');
    System.debug('QuoteLineItem:');
    System.debug('  Product: ' + qli.Product2.Name);
    System.debug('  Quantity: ' + qli.Quantity);
    System.debug('  Unit Price: ' + qli.UnitPrice);
    System.debug('  Service Date: ' + qli.ServiceDate);

    System.debug('');
    System.debug('═══════════════════════════════════════');
    System.debug('NEXT STEPS:');
    System.debug('═══════════════════════════════════════');
    System.debug('1. Quote is in Draft status');
    System.debug('2. Convert Quote to Order (Quote-to-Order flow)');
    System.debug('3. Order creates Asset State Periods');
    System.debug('4. Asset State Periods show quantity = 0 for freeze period');
    System.debug('5. Billing automatically adjusts during freeze');

} else {
    System.debug('');
    System.debug('❌ ERROR: ' + result.error);
}

System.debug('');
System.debug('═══════════════════════════════════════');
System.debug('TEST COMPLETE');
System.debug('═══════════════════════════════════════');
