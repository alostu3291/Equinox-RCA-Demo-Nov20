// Find recent Quotes and their QuoteActions to understand amendment pattern

System.debug('═══════════════════════════════════════');
System.debug('SEARCHING FOR AMENDMENT QUOTES');
System.debug('═══════════════════════════════════════\n');

// Query recent Quotes
List<Quote> quotes = [
    SELECT Id, Name, Status, QuoteNumber, AccountId, CreatedDate
    FROM Quote
    ORDER BY CreatedDate DESC
    LIMIT 5
];

System.debug('Found ' + quotes.size() + ' recent Quotes:\n');
for (Quote q : quotes) {
    System.debug('Quote: ' + q.Name + ' (' + q.Id + ')');
    System.debug('  Status: ' + q.Status);
    System.debug('  Created: ' + q.CreatedDate);
    
    // Check for QuoteActions
    List<QuoteAction> actions = [
        SELECT Id, Type, Subtype, SourceAssetId
        FROM QuoteAction
        WHERE QuoteId = :q.Id
    ];
    
    System.debug('  QuoteActions: ' + actions.size());
    for (QuoteAction action : actions) {
        System.debug('    - Type: ' + action.Type + ', Subtype: ' + action.Subtype);
        System.debug('      SourceAsset: ' + action.SourceAssetId);
    }
    System.debug('');
}

// Check if we can find any QuoteActions at all
System.debug('\n═══════════════════════════════════════');
System.debug('ALL QUOTEACTIONS IN ORG:');
System.debug('═══════════════════════════════════════\n');

List<QuoteAction> allActions = [
    SELECT Id, QuoteId, Type, Subtype, SourceAssetId
    FROM QuoteAction
    LIMIT 10
];

System.debug('Found ' + allActions.size() + ' QuoteActions total\n');
for (QuoteAction action : allActions) {
    System.debug('QuoteAction: ' + action.Id);
    System.debug('  Quote: ' + action.QuoteId);
    System.debug('  Type: ' + action.Type);
    System.debug('  Subtype: ' + action.Subtype);
    System.debug('  SourceAsset: ' + action.SourceAssetId);
    System.debug('');
}

if (allActions.isEmpty()) {
    System.debug('No QuoteActions found. This org may not use Quote-based amendments.');
    System.debug('Alternative: Use Asset Lifecycle Management API directly.');
}
