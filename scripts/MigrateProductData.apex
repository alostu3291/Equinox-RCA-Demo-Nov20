/**
 * Execute Anonymous Script: Product Attribute Migration
 *
 * This script should be run in the following order:
 * 1. After deploying all metadata
 * 2. After creating Attribute Definitions in Setup
 * 3. After importing Club Location data
 *
 * To run: Copy this entire file and paste into Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Starting Product Attribute Migration');
System.debug('========================================');

// STEP 1: Validate Prerequisites
System.debug('\n--- Step 1: Validating Prerequisites ---');

// Check Attribute Definitions exist
List<AttributeDefinition> attrDefs = [SELECT Id, Name FROM AttributeDefinition];
System.debug('Attribute Definitions found: ' + attrDefs.size());

if (attrDefs.size() < 9) {
    System.debug('⚠️  WARNING: Expected 9 attribute definitions, found ' + attrDefs.size());
    System.debug('Please create all attribute definitions before running this script.');
} else {
    System.debug('✅ All attribute definitions found');
}

// Check Club Locations exist
List<Club_Location__c> locations = [SELECT Id, Name FROM Club_Location__c WHERE Active__c = true];
System.debug('Active Club Locations found: ' + locations.size());

if (locations.isEmpty()) {
    System.debug('⚠️  WARNING: No club locations found');
    System.debug('Please import club location data before running this script.');
} else {
    System.debug('✅ Club locations found:');
    for (Club_Location__c loc : locations) {
        System.debug('   - ' + loc.Name);
    }
}

// STEP 2: Check existing Product Attributes
System.debug('\n--- Step 2: Checking Existing Attributes ---');
List<ProductAttribute> existingAttrs = [SELECT Id FROM ProductAttribute];
System.debug('Existing ProductAttribute records: ' + existingAttrs.size());

if (!existingAttrs.isEmpty()) {
    System.debug('⚠️  WARNING: ProductAttribute records already exist');
    System.debug('Do you want to delete and recreate? (If yes, uncomment the delete line below)');
    // Uncomment next line to delete existing attributes and start fresh
    // delete existingAttrs;
    // System.debug('✅ Deleted ' + existingAttrs.size() + ' existing attributes');
}

// STEP 3: Execute Product Attribute Assignment
System.debug('\n--- Step 3: Assigning Product Attributes ---');

try {
    // Call the service to assign attributes
    ProductAttributeAssignmentService.assignAttributesToAllProducts();

    // Verify results
    List<ProductAttribute> newAttrs = [SELECT Id FROM ProductAttribute];
    System.debug('✅ Successfully created ' + newAttrs.size() + ' product attributes');

    // Show breakdown by attribute type
    List<AggregateResult> attrBreakdown = [
        SELECT AttributeDefinition.Name, COUNT(Id) attrCount
        FROM ProductAttribute
        GROUP BY AttributeDefinition.Name
    ];

    System.debug('\nAttribute Breakdown:');
    for (AggregateResult ar : attrBreakdown) {
        System.debug('   - ' + ar.get('Name') + ': ' + ar.get('attrCount'));
    }

    // Show products with attributes
    List<AggregateResult> productBreakdown = [
        SELECT Product2.Name, COUNT(Id) attrCount
        FROM ProductAttribute
        WHERE Product2.Name LIKE '%Membership%'
        GROUP BY Product2.Name
    ];

    System.debug('\nSample Products with Attributes:');
    for (AggregateResult ar : productBreakdown) {
        System.debug('   - ' + ar.get('Name') + ': ' + ar.get('attrCount') + ' attributes');
    }

} catch (Exception e) {
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}

// STEP 4: Validation Queries
System.debug('\n--- Step 4: Running Validation Queries ---');

// Check for products without attributes
List<Product2> productsWithoutAttrs = [
    SELECT Id, Name
    FROM Product2
    WHERE IsActive = true
    AND Id NOT IN (SELECT ProductId FROM ProductAttribute)
    LIMIT 10
];

if (!productsWithoutAttrs.isEmpty()) {
    System.debug('⚠️  Products WITHOUT attributes (' + productsWithoutAttrs.size() + ' found):');
    for (Product2 prod : productsWithoutAttrs) {
        System.debug('   - ' + prod.Name);
    }
} else {
    System.debug('✅ All active products have attributes assigned');
}

// Show attribute assignments for key products
System.debug('\nSample Attribute Assignments:');

List<ProductAttribute> sampleAttrs = [
    SELECT Product2.Name, AttributeDefinition.Name, Value
    FROM ProductAttribute
    WHERE Product2.Name IN ('Equinox All Access Membership', 'Equinox Single Club Membership', 'Family Add-on Membership')
    ORDER BY Product2.Name, AttributeDefinition.Name
    LIMIT 50
];

String currentProduct = '';
for (ProductAttribute attr : sampleAttrs) {
    if (currentProduct != attr.Product2.Name) {
        currentProduct = attr.Product2.Name;
        System.debug('\n' + currentProduct + ':');
    }
    System.debug('   ' + attr.AttributeDefinition.Name + ' = ' + attr.Value);
}

System.debug('\n========================================');
System.debug('Migration Complete!');
System.debug('========================================');
System.debug('\nNext Steps:');
System.debug('1. Review the attribute assignments above');
System.debug('2. Test the membershipSelector LWC component');
System.debug('3. Verify pricing calculations');
System.debug('4. Train sales team on new functionality');
