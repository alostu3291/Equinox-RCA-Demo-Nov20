/**
 * Test Freeze Request for Term Monthly Subscription - Joan Arcadia
 *
 * This tests the enhanced freeze logic that sets EndDate for Term subscriptions
 */

System.debug('========================================');
System.debug('Testing Freeze for Term Monthly Subscription');
System.debug('Account: Joan Arcadia');
System.debug('========================================');

// Step 1: Find Joan Arcadia's account and asset
List<Account> accounts = [
    SELECT Id, Name
    FROM Account
    WHERE Name = 'Joan Arcadia'
    LIMIT 1
];

if (accounts.isEmpty()) {
    System.debug('ERROR: Joan Arcadia account not found');
    return;
}

Account joanAccount = accounts[0];
System.debug('Found Account: ' + joanAccount.Name + ' (ID: ' + joanAccount.Id + ')');

// Query her asset (Term Monthly subscription)
List<Asset> assets = [
    SELECT Id, Name, Status, Quantity,
           LifecycleStartDate, LifecycleEndDate,
           Product2Id, Product2.Name, AccountId
    FROM Asset
    WHERE AccountId = :joanAccount.Id
    LIMIT 1
];

if (assets.isEmpty()) {
    System.debug('ERROR: No assets found for Joan Arcadia');
    return;
}

Asset termAsset = assets[0];
System.debug('');
System.debug('Found Asset:');
System.debug('  Name: ' + termAsset.Name);
System.debug('  Product: ' + termAsset.Product2.Name);
System.debug('  LifecycleStartDate: ' + termAsset.LifecycleStartDate);
System.debug('  LifecycleEndDate: ' + termAsset.LifecycleEndDate);
System.debug('  Status: ' + termAsset.Status);

// Step 2: Create a freeze request (14-day freeze)
Date freezeStart = Date.today().addDays(7);
Date freezeEnd = Date.today().addDays(21); // 14-day freeze

System.debug('');
System.debug('Creating Freeze Request:');
System.debug('  Start: ' + freezeStart);
System.debug('  End: ' + freezeEnd);
System.debug('  Duration: 14 days');

FreezeRequest__c freezeRequest = new FreezeRequest__c(
    Asset__c = termAsset.Id,
    Account__c = termAsset.AccountId,
    Status__c = 'Approved', // Set to Approved to trigger quote creation
    Requested_Start_Date__c = freezeStart,
    Requested_End_Date__c = freezeEnd,
    Reason_Category__c = 'Personal',
    Reason_Notes__c = 'Testing Term Monthly freeze with EndDate'
);
insert freezeRequest;

System.debug('Freeze Request created: ' + freezeRequest.Id);

// Step 3: Create the freeze amendment quote
System.debug('');
System.debug('Creating Freeze Amendment Quote...');

FreezeAmendmentQuoteService.AmendmentResult result =
    FreezeAmendmentQuoteService.createFreezeAmendmentQuote(freezeRequest);

if (!result.success) {
    System.debug('ERROR creating quote: ' + result.message);
    System.debug('Error details: ' + result.error);
    return;
}

System.debug('SUCCESS! Quote created: ' + result.quoteId);
System.debug('');

// Step 4: Verify the QuoteLineItems have correct fields
System.debug('========================================');
System.debug('Verifying QuoteLineItems...');
System.debug('========================================');

List<QuoteLineItem> qlis = [
    SELECT Id, Product2.Name, Quantity, StartQuantity,
           ServiceDate, StartDate, EndDate,
           BillingFrequency, PeriodBoundary,
           QuoteActionId, QuoteAction.Type
    FROM QuoteLineItem
    WHERE QuoteId = :result.quoteId
    ORDER BY ServiceDate ASC
];

System.debug('Found ' + qlis.size() + ' QuoteLineItems');
System.debug('');

Integer lineNum = 1;
for (QuoteLineItem qli : qlis) {
    System.debug('Line ' + lineNum + ' (' + qli.QuoteAction.Type + '):');
    System.debug('  Product: ' + qli.Product2.Name);
    System.debug('  Quantity: ' + qli.Quantity);
    System.debug('  StartQuantity: ' + qli.StartQuantity);
    System.debug('  ServiceDate: ' + qli.ServiceDate);
    System.debug('  StartDate: ' + qli.StartDate);
    System.debug('  EndDate: ' + qli.EndDate + ' <- SHOULD BE ' + termAsset.LifecycleEndDate?.date());
    System.debug('  BillingFrequency: ' + qli.BillingFrequency);
    System.debug('  PeriodBoundary: ' + qli.PeriodBoundary);

    // Validate EndDate
    if (qli.EndDate == null) {
        System.debug('  WARNING: EndDate is NULL for Term subscription!');
    } else if (qli.EndDate == termAsset.LifecycleEndDate?.date()) {
        System.debug('  PASS: EndDate matches Asset LifecycleEndDate');
    } else {
        System.debug('  FAIL: EndDate does not match Asset LifecycleEndDate');
    }

    System.debug('');
    lineNum++;
}

// Step 5: Verify both lines have EndDate set
System.debug('========================================');
System.debug('Test Results:');
System.debug('========================================');

Boolean allLinesHaveEndDate = true;
Boolean allEndDatesMatch = true;

for (QuoteLineItem qli : qlis) {
    if (qli.EndDate == null) {
        allLinesHaveEndDate = false;
        System.debug('FAIL: QuoteLineItem ' + qli.Id + ' missing EndDate');
    }
    if (qli.EndDate != termAsset.LifecycleEndDate?.date()) {
        allEndDatesMatch = false;
        System.debug('FAIL: QuoteLineItem ' + qli.Id + ' EndDate mismatch');
    }
}

if (allLinesHaveEndDate && allEndDatesMatch && qlis.size() == 2) {
    System.debug('PASS: All QuoteLineItems have correct EndDate = ' + termAsset.LifecycleEndDate?.date());
    System.debug('PASS: Ready for Quote-to-Order conversion');
} else {
    System.debug('FAIL: Some validation checks failed');
    System.debug('  Lines with EndDate: ' + allLinesHaveEndDate);
    System.debug('  EndDates match Asset: ' + allEndDatesMatch);
    System.debug('  Expected 2 lines, found: ' + qlis.size());
}

System.debug('');
System.debug('========================================');
System.debug('Next Steps:');
System.debug('1. Open Quote: ' + result.quoteId);
System.debug('2. Verify EndDate field on both QuoteLineItems');
System.debug('3. Convert Quote to Order');
System.debug('4. Verify AssetStatePeriod EndDate');
System.debug('========================================');
