/**
 * Debug order creation step by step
 */

System.debug('=== DEBUG ORDER CREATION ===');

// Step 1: Check tier name mapping
String tierName = 'All Access';
String membershipCode = null;

String lowerTier = tierName.toLowerCase();
System.debug('Tier name: "' + tierName + '"');
System.debug('Lowercase: "' + lowerTier + '"');

if (lowerTier.contains('select') && !lowerTier.contains('all access')) {
    membershipCode = 'EQ_SELECT_V2';
} else if (lowerTier.contains('all access')) {
    membershipCode = 'EQ_ALL_ACCESS_V2';
} else if (lowerTier.contains('destination') && lowerTier.contains('hy')) {
    membershipCode = 'EQ_DEST_HY_V2';
} else if (lowerTier.contains('destination')) {
    membershipCode = 'EQ_DESTINATION_V2';
}

System.debug('Mapped to product code: ' + membershipCode);

// Step 2: Check if product exists
List<Product2> products = [
    SELECT Id, Name, ProductCode
    FROM Product2
    WHERE ProductCode = :membershipCode
    AND IsActive = true
];

System.debug('Products found: ' + products.size());
if (!products.isEmpty()) {
    System.debug('  Product: ' + products[0].Name + ' (' + products[0].Id + ')');
}

// Step 3: Check pricebook
Id stdPricebookId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
System.debug('Standard Pricebook: ' + stdPricebookId);

if (!products.isEmpty()) {
    List<PricebookEntry> pbes = [
        SELECT Id, UnitPrice, IsActive
        FROM PricebookEntry
        WHERE Product2Id = :products[0].Id
        AND Pricebook2Id = :stdPricebookId
    ];

    System.debug('Pricebook entries found: ' + pbes.size());
    for (PricebookEntry pbe : pbes) {
        System.debug('  PBE: ' + pbe.Id + ' - $' + pbe.UnitPrice + ' (Active: ' + pbe.IsActive + ')');
    }
}

System.debug('=== END DEBUG ===');
