// Examine a specific Amend-type QuoteAction
String quoteActionId = '7ocKZ000000sj7VYAQ'; // Type: Amend

QuoteAction qa = [
    SELECT Id, QuoteId, SourceAssetId, Type, Subtype,
           Quote.Name, Quote.Status, Quote.AccountId
    FROM QuoteAction
    WHERE Id = :quoteActionId
];

System.debug('═══════════════════════════════════════');
System.debug('QUOTEACTION (Type: Amend)');
System.debug('═══════════════════════════════════════');
System.debug('ID: ' + qa.Id);
System.debug('Type: ' + qa.Type);
System.debug('Subtype: ' + qa.Subtype);
System.debug('SourceAsset: ' + qa.SourceAssetId);
System.debug('Quote: ' + qa.QuoteId);
System.debug('Quote Name: ' + qa.Quote.Name);
System.debug('Quote Status: ' + qa.Quote.Status);

// Get the Quote details
Quote quote = [
    SELECT Id, Name, Status, AccountId, OpportunityId
    FROM Quote
    WHERE Id = :qa.QuoteId
];

System.debug('\n═══════════════════════════════════════');
System.debug('ASSOCIATED QUOTE');
System.debug('═══════════════════════════════════════');
System.debug('ID: ' + quote.Id);
System.debug('Name: ' + quote.Name);
System.debug('Status: ' + quote.Status);
System.debug('Account: ' + quote.AccountId);
System.debug('Opportunity: ' + quote.OpportunityId);

// Get Quote Line Items
List<QuoteLineItem> lines = [
    SELECT Id, Product2.Name, Quantity, UnitPrice, ServiceDate
    FROM QuoteLineItem
    WHERE QuoteId = :quote.Id
];

System.debug('\n═══════════════════════════════════════');
System.debug('QUOTE LINE ITEMS (' + lines.size() + ')');
System.debug('═══════════════════════════════════════');
for (QuoteLineItem line : lines) {
    System.debug('Product: ' + line.Product2.Name);
    System.debug('  Quantity: ' + line.Quantity);
    System.debug('  Service Date: ' + line.ServiceDate);
}

// Get the Source Asset
Asset asset = [
    SELECT Id, Name, Product2.Name, Quantity, Status
    FROM Asset
    WHERE Id = :qa.SourceAssetId
];

System.debug('\n═══════════════════════════════════════');
System.debug('SOURCE ASSET');
System.debug('═══════════════════════════════════════');
System.debug('Name: ' + asset.Name);
System.debug('Product: ' + asset.Product2.Name);
System.debug('Quantity: ' + asset.Quantity);
System.debug('Status: ' + asset.Status);

System.debug('\n═══════════════════════════════════════');
System.debug('FREEZE AMENDMENT APPROACH:');
System.debug('═══════════════════════════════════════');
System.debug('1. Create Quote (Account + Opportunity)');
System.debug('2. Create QuoteAction:');
System.debug('   - Type = "Amend"');
System.debug('   - SourceAssetId = Asset to freeze');
System.debug('3. Create QuoteLineItem:');
System.debug('   - Product = Asset.Product');
System.debug('   - Quantity = 0 (for freeze period)');
System.debug('   - ServiceDate = freeze start');
System.debug('4. Convert Quote → Order → AssetStatePeriods');
