// Examine the amendment Quote - corrected field names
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
    System.debug('  Service Date: ' + line.ServiceDate);
    System.debug('');
}

// Query Quote Actions - THIS IS THE KEY!
List<QuoteAction> quoteActions = [
    SELECT Id, QuoteId, SourceAssetId, Type, Subtype
    FROM QuoteAction
    WHERE QuoteId = :quoteId
];

System.debug('═══════════════════════════════════════');
System.debug('QUOTE ACTIONS (' + quoteActions.size() + ') ⭐ KEY!');
System.debug('═══════════════════════════════════════');

for (QuoteAction action : quoteActions) {
    System.debug('QuoteAction ID: ' + action.Id);
    System.debug('  Type: ' + action.Type);
    System.debug('  Subtype: ' + action.Subtype);
    System.debug('  Source Asset ID: ' + action.SourceAssetId);
    
    // Get Asset details
    if (action.SourceAssetId != null) {
        Asset asset = [
            SELECT Id, Name, Product2.Name, Quantity, Status
            FROM Asset
            WHERE Id = :action.SourceAssetId
        ];
        System.debug('  → Asset: ' + asset.Name);
        System.debug('  → Product: ' + asset.Product2.Name);
        System.debug('  → Current Qty: ' + asset.Quantity);
        System.debug('  → Status: ' + asset.Status);
    }
    System.debug('');
}

System.debug('═══════════════════════════════════════');
System.debug('FREEZE AMENDMENT PATTERN:');
System.debug('═══════════════════════════════════════');
System.debug('1. Create Quote for Account/Opportunity');
System.debug('2. Create QuoteAction:');
System.debug('   - QuoteId = new Quote');
System.debug('   - SourceAssetId = Asset to freeze');
System.debug('   - Type = amendment type');
System.debug('   - Subtype = ?');
System.debug('3. Create QuoteLineItem with quantity change');
System.debug('4. Quote → Order → Asset State Periods');
