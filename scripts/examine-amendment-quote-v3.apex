// Examine the amendment Quote and its structure
String quoteId = '0QLKZ000000dxyt4AA';

// Try standard Quote object
Quote quote = [
    SELECT Id, Name, Status, QuoteNumber, ExpirationDate, 
           AccountId, OpportunityId, ContractId
    FROM Quote 
    WHERE Id = :quoteId
];

System.debug('═══════════════════════════════════════');
System.debug('QUOTE DETAILS');
System.debug('═══════════════════════════════════════');
System.debug('Quote ID: ' + quote.Id);
System.debug('Name: ' + quote.Name);
System.debug('Quote Number: ' + quote.QuoteNumber);
System.debug('Status: ' + quote.Status);
System.debug('Account: ' + quote.AccountId);
System.debug('Opportunity: ' + quote.OpportunityId);

// Query Quote Line Items
System.debug('\n═══════════════════════════════════════');
System.debug('QUOTE LINE ITEMS');
System.debug('═══════════════════════════════════════');

List<QuoteLineItem> quoteLines = [
    SELECT Id, Product2.Name, Quantity, UnitPrice, TotalPrice,
           ServiceDate, PricebookEntryId
    FROM QuoteLineItem
    WHERE QuoteId = :quoteId
    ORDER BY LineNumber
];

System.debug('Found ' + quoteLines.size() + ' quote line items');
for (QuoteLineItem line : quoteLines) {
    System.debug('\nLine Item: ' + line.Id);
    System.debug('  Product: ' + line.Product2.Name);
    System.debug('  Quantity: ' + line.Quantity);
    System.debug('  Unit Price: ' + line.UnitPrice);
    System.debug('  Service Date: ' + line.ServiceDate);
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

System.debug('Found: ' + usageAssignments.size());
for (ApplicationUsageAssignment ua : usageAssignments) {
    System.debug('  Assignment: ' + ua.Id);
    System.debug('  Start: ' + ua.StartDate + ' End: ' + ua.EndDate);
}

// Query Quote Actions - THIS IS THE KEY!
System.debug('\n═══════════════════════════════════════');
System.debug('QUOTE ACTIONS (KEY FOR AMENDMENTS)');
System.debug('═══════════════════════════════════════');

List<QuoteAction> quoteActions = [
    SELECT Id, QuoteId, AssetId, ActionType, Quantity, StartDate, EndDate
    FROM QuoteAction
    WHERE QuoteId = :quoteId
];

System.debug('Found: ' + quoteActions.size() + ' quote actions');
for (QuoteAction action : quoteActions) {
    System.debug('\n  QuoteAction: ' + action.Id);
    System.debug('  Action Type: ' + action.ActionType);
    System.debug('  Quantity: ' + action.Quantity);
    System.debug('  Start Date: ' + action.StartDate);
    System.debug('  End Date: ' + action.EndDate);
    System.debug('  Asset ID: ' + action.AssetId);
}

// Query the linked Asset
if (!quoteActions.isEmpty() && quoteActions[0].AssetId != null) {
    System.debug('\n═══════════════════════════════════════');
    System.debug('LINKED ASSET');
    System.debug('═══════════════════════════════════════');
    
    Asset linkedAsset = [
        SELECT Id, Name, Product2.Name, Quantity, Status
        FROM Asset
        WHERE Id = :quoteActions[0].AssetId
    ];
    
    System.debug('Asset: ' + linkedAsset.Name);
    System.debug('  Product: ' + linkedAsset.Product2.Name);
    System.debug('  Current Qty: ' + linkedAsset.Quantity);
    System.debug('  Status: ' + linkedAsset.Status);
}

System.debug('\n═══════════════════════════════════════');
System.debug('KEY PATTERN FOR FREEZE AMENDMENTS:');
System.debug('═══════════════════════════════════════');
System.debug('1. Create Quote linked to Account');
System.debug('2. Create QuoteAction linking to Asset');
System.debug('3. Set ActionType (e.g., "Quantity Change")');
System.debug('4. Set Quantity to change (e.g., -1 for freeze)');
System.debug('5. Set StartDate = freeze start');
System.debug('6. Set EndDate = freeze end');
System.debug('7. Convert Quote → Order → Assets update');
