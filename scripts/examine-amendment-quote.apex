// Examine the amendment Quote and its structure
String quoteId = '0QLKZ000000dxyt4AA';

// Query the Quote with all relevant fields
SBQQ__Quote__c quote = [
    SELECT Id, Name, SBQQ__Status__c, SBQQ__Type__c, SBQQ__StartDate__c, 
           SBQQ__EndDate__c, SBQQ__Account__c, SBQQ__Opportunity2__c,
           SBQQ__MasterContract__c, SBQQ__SubscriptionTerm__c,
           EffectiveDate, ExpirationDate
    FROM SBQQ__Quote__c 
    WHERE Id = :quoteId
];

System.debug('═══════════════════════════════════════');
System.debug('QUOTE DETAILS');
System.debug('═══════════════════════════════════════');
System.debug('Quote ID: ' + quote.Id);
System.debug('Name: ' + quote.Name);
System.debug('Status: ' + quote.SBQQ__Status__c);
System.debug('Type: ' + quote.SBQQ__Type__c);
System.debug('Start Date: ' + quote.SBQQ__StartDate__c);
System.debug('End Date: ' + quote.SBQQ__EndDate__c);
System.debug('Effective Date: ' + quote.EffectiveDate);
System.debug('Expiration Date: ' + quote.ExpirationDate);
System.debug('Account: ' + quote.SBQQ__Account__c);
System.debug('Opportunity: ' + quote.SBQQ__Opportunity2__c);
System.debug('Master Contract: ' + quote.SBQQ__MasterContract__c);

// Query Quote Lines
System.debug('\n═══════════════════════════════════════');
System.debug('QUOTE LINES');
System.debug('═══════════════════════════════════════');

List<SBQQ__QuoteLine__c> quoteLines = [
    SELECT Id, SBQQ__Product__r.Name, SBQQ__Quantity__c, SBQQ__NetPrice__c,
           SBQQ__StartDate__c, SBQQ__EndDate__c, SBQQ__PricebookEntryId__c,
           SBQQ__UpgradedAsset__c, SBQQ__RequiredBy__c
    FROM SBQQ__QuoteLine__c
    WHERE SBQQ__Quote__c = :quoteId
    ORDER BY SBQQ__Number__c
];

for (SBQQ__QuoteLine__c line : quoteLines) {
    System.debug('\nQuote Line: ' + line.Id);
    System.debug('  Product: ' + line.SBQQ__Product__r.Name);
    System.debug('  Quantity: ' + line.SBQQ__Quantity__c);
    System.debug('  Net Price: ' + line.SBQQ__NetPrice__c);
    System.debug('  Start Date: ' + line.SBQQ__StartDate__c);
    System.debug('  End Date: ' + line.SBQQ__EndDate__c);
    System.debug('  Upgraded Asset: ' + line.SBQQ__UpgradedAsset__c);
}

// Query Application Usage Assignments
System.debug('\n═══════════════════════════════════════');
System.debug('APPLICATION USAGE ASSIGNMENTS');
System.debug('═══════════════════════════════════════');

List<ApplicationUsageAssignment> usageAssignments = [
    SELECT Id, QuoteId, Status, StartDate, EndDate
    FROM ApplicationUsageAssignment
    WHERE QuoteId = :quoteId
];

System.debug('Found ' + usageAssignments.size() + ' usage assignments');
for (ApplicationUsageAssignment assign : usageAssignments) {
    System.debug('\nUsage Assignment: ' + assign.Id);
    System.debug('  Status: ' + assign.Status);
    System.debug('  Start Date: ' + assign.StartDate);
    System.debug('  End Date: ' + assign.EndDate);
}

// Query Quote Actions
System.debug('\n═══════════════════════════════════════');
System.debug('QUOTE ACTIONS');
System.debug('═══════════════════════════════════════');

List<QuoteAction> quoteActions = [
    SELECT Id, QuoteId, AssetId, ActionType, Quantity, StartDate, EndDate,
           Asset.Name, Asset.Product2.Name, Asset.Quantity
    FROM QuoteAction
    WHERE QuoteId = :quoteId
];

System.debug('Found ' + quoteActions.size() + ' quote actions');
for (QuoteAction action : quoteActions) {
    System.debug('\nQuote Action: ' + action.Id);
    System.debug('  Action Type: ' + action.ActionType);
    System.debug('  Quantity: ' + action.Quantity);
    System.debug('  Start Date: ' + action.StartDate);
    System.debug('  End Date: ' + action.EndDate);
    System.debug('  Asset ID: ' + action.AssetId);
    System.debug('  Asset Name: ' + action.Asset.Name);
    System.debug('  Asset Product: ' + action.Asset.Product2.Name);
    System.debug('  Asset Current Qty: ' + action.Asset.Quantity);
}

System.debug('\n═══════════════════════════════════════');
System.debug('KEY TAKEAWAYS');
System.debug('═══════════════════════════════════════');
System.debug('1. Quote Type determines amendment vs new');
System.debug('2. QuoteActions link amendments to original Assets');
System.debug('3. Effective dates control when changes apply');
System.debug('4. Quantity changes flow through Quote → Order → Asset');
