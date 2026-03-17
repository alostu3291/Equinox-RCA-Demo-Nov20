// Examine the amendment Quote - focus on Quote and QuoteAction
String quoteId = '0QLKZ000000dxyt4AA';

Quote quote = [
    SELECT Id, Name, Status, QuoteNumber, AccountId, OpportunityId
    FROM Quote 
    WHERE Id = :quoteId
];

System.debug('═══════════════════════════════════════');
System.debug('QUOTE DETAILS');
System.debug('═══════════════════════════════════════');
System.debug('ID: ' + quote.Id);
System.debug('Name: ' + quote.Name);
System.debug('Status: ' + quote.Status);
System.debug('Account: ' + quote.AccountId);

// Query Quote Line Items
List<QuoteLineItem> quoteLines = [
    SELECT Id, Product2.Name, Quantity, UnitPrice, ServiceDate
    FROM QuoteLineItem
    WHERE QuoteId = :quoteId
    ORDER BY LineNumber
];

System.debug('\n═══════════════════════════════════════');
System.debug('QUOTE LINE ITEMS (' + quoteLines.size() + ')');
System.debug('═══════════════════════════════════════');
for (QuoteLineItem line : quoteLines) {
    System.debug('Product: ' + line.Product2.Name);
    System.debug('  Quantity: ' + line.Quantity);
    System.debug('  Unit Price: ' + line.UnitPrice);
    System.debug('  Service Date: ' + line.ServiceDate);
    System.debug('');
}

// Query Quote Actions - THIS IS THE KEY!
List<QuoteAction> quoteActions = [
    SELECT Id, QuoteId, AssetId, ActionType, Quantity, StartDate, EndDate
    FROM QuoteAction
    WHERE QuoteId = :quoteId
];

System.debug('═══════════════════════════════════════');
System.debug('QUOTE ACTIONS (' + quoteActions.size() + ') ⭐ KEY!');
System.debug('═══════════════════════════════════════');

for (QuoteAction action : quoteActions) {
    System.debug('QuoteAction ID: ' + action.Id);
    System.debug('  Action Type: ' + action.ActionType);
    System.debug('  Quantity: ' + action.Quantity);
    System.debug('  Start Date: ' + action.StartDate);
    System.debug('  End Date: ' + action.EndDate);
    System.debug('  Asset ID: ' + action.AssetId);
    
    // Get Asset details
    if (action.AssetId != null) {
        Asset asset = [
            SELECT Name, Product2.Name, Quantity
            FROM Asset
            WHERE Id = :action.AssetId
        ];
        System.debug('  → Asset: ' + asset.Name);
        System.debug('  → Product: ' + asset.Product2.Name);
        System.debug('  → Current Qty: ' + asset.Quantity);
    }
    System.debug('');
}

System.debug('═══════════════════════════════════════');
System.debug('FREEZE AMENDMENT PATTERN:');
System.debug('═══════════════════════════════════════');
System.debug('1. Create Quote for Account');
System.debug('2. Create QuoteAction:');
System.debug('   - Link to Asset via AssetId');
System.debug('   - ActionType = ?');
System.debug('   - Quantity = change (-1 for freeze)');
System.debug('   - StartDate = freeze start');
System.debug('   - EndDate = freeze end');
System.debug('3. Quote → Order → Asset update');
