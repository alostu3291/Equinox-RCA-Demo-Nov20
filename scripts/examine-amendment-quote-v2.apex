// Examine the amendment Quote and its structure
String quoteId = '0QLKZ000000dxyt4AA';

// Try standard Quote object first
List<Quote> quotes = [
    SELECT Id, Name, Status, QuoteNumber, ExpirationDate, 
           AccountId, OpportunityId, ContractId
    FROM Quote 
    WHERE Id = :quoteId
    LIMIT 1
];

if (quotes.isEmpty()) {
    System.debug('Quote not found with ID: ' + quoteId);
} else {
    Quote quote = quotes[0];
    
    System.debug('═══════════════════════════════════════');
    System.debug('QUOTE DETAILS');
    System.debug('═══════════════════════════════════════');
    System.debug('Quote ID: ' + quote.Id);
    System.debug('Name: ' + quote.Name);
    System.debug('Quote Number: ' + quote.QuoteNumber);
    System.debug('Status: ' + quote.Status);
    System.debug('Expiration Date: ' + quote.ExpirationDate);
    System.debug('Account: ' + quote.AccountId);
    System.debug('Opportunity: ' + quote.OpportunityId);
    System.debug('Contract: ' + quote.ContractId);
    
    // Query Quote Line Items
    System.debug('\n═══════════════════════════════════════');
    System.debug('QUOTE LINE ITEMS');
    System.debug('═══════════════════════════════════════');
    
    List<QuoteLineItem> quoteLines = [
        SELECT Id, Product2.Name, Quantity, UnitPrice, TotalPrice,
               ServiceDate, EndDate__c, PricebookEntryId
        FROM QuoteLineItem
        WHERE QuoteId = :quoteId
        ORDER BY LineNumber
    ];
    
    System.debug('Found ' + quoteLines.size() + ' quote line items');
    for (QuoteLineItem line : quoteLines) {
        System.debug('\nQuote Line Item: ' + line.Id);
        System.debug('  Product: ' + line.Product2.Name);
        System.debug('  Quantity: ' + line.Quantity);
        System.debug('  Unit Price: ' + line.UnitPrice);
        System.debug('  Total Price: ' + line.TotalPrice);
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
        if (action.Asset != null) {
            System.debug('  Asset Name: ' + action.Asset.Name);
            System.debug('  Asset Product: ' + action.Asset.Product2.Name);
            System.debug('  Asset Current Qty: ' + action.Asset.Quantity);
        }
    }
}

System.debug('\n═══════════════════════════════════════');
System.debug('NEXT: Examine object schema');
System.debug('═══════════════════════════════════════');
