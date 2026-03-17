/**
 * Configure Products for Freeze Management
 *
 * This script sets up freeze settings for all membership products.
 * Customize the query and settings based on your product structure.
 */

System.debug('=== Product Freeze Configuration ===\n');

// STEP 1: Query products that should allow freezes
// Customize this query based on your product naming/family structure
List<Product2> products = [
    SELECT Id, Name, Family, Allows_Freezes__c,
           Apply_Freeze_Fee__c, Freeze_Fee_Amount__c
    FROM Product2
    WHERE IsActive = true
    // Uncomment and customize based on your needs:
    // AND (Family = 'Membership' OR Name LIKE '%Membership%')
    LIMIT 100
];

System.debug('Found ' + products.size() + ' products to configure\n');

if (products.isEmpty()) {
    System.debug('⚠️ No products found. Update the query in this script to match your products.');
    System.debug('Example filters:');
    System.debug('  - WHERE Family = \'Membership\'');
    System.debug('  - WHERE Name LIKE \'%Gym%\'');
    System.debug('  - WHERE ProductCode LIKE \'MEMB%\'');
} else {
    // STEP 2: Configure freeze settings
    Integer configured = 0;

    for (Product2 product : products) {
        System.debug('Configuring: ' + product.Name);

        // Enable freezes for all products
        product.Allows_Freezes__c = true;

        // OPTION A: No freeze fee (most common for gyms)
        product.Apply_Freeze_Fee__c = false;
        product.Freeze_Fee_Amount__c = null;

        // OPTION B: Apply freeze fee (uncomment if needed)
        // product.Apply_Freeze_Fee__c = true;
        // product.Freeze_Fee_Amount__c = 10.00;

        // OPTION C: Apply fee only to certain products (example)
        // if (product.Name.contains('Basic')) {
        //     product.Apply_Freeze_Fee__c = true;
        //     product.Freeze_Fee_Amount__c = 10.00;
        // } else {
        //     product.Apply_Freeze_Fee__c = false;
        //     product.Freeze_Fee_Amount__c = null;
        // }

        configured++;
    }

    // STEP 3: Save changes
    System.debug('\nUpdating ' + configured + ' products...');

    try {
        update products;
        System.debug('✅ Successfully configured ' + configured + ' products!\n');

        // Display summary
        System.debug('=== Configuration Summary ===');
        for (Product2 p : products) {
            String feeInfo = p.Apply_Freeze_Fee__c ?
                ' (Fee: $' + p.Freeze_Fee_Amount__c + ')' :
                ' (No fee)';
            System.debug('✓ ' + p.Name + ' - Freezes: ' +
                (p.Allows_Freezes__c ? 'ENABLED' : 'DISABLED') + feeInfo);
        }

    } catch (Exception e) {
        System.debug('❌ Error updating products: ' + e.getMessage());
    }
}

// STEP 4: Verify configuration
System.debug('\n=== Verification ===');
Integer freezeEnabled = [
    SELECT COUNT()
    FROM Product2
    WHERE Allows_Freezes__c = true
];
System.debug('Products with freezes enabled: ' + freezeEnabled);

Integer withFee = [
    SELECT COUNT()
    FROM Product2
    WHERE Apply_Freeze_Fee__c = true
];
System.debug('Products with freeze fee: ' + withFee);

System.debug('\n✅ Product configuration complete!');

// NEXT STEPS:
System.debug('\n=== Next Steps ===');
System.debug('1. Review the configured products above');
System.debug('2. Adjust freeze fees if needed');
System.debug('3. Test freeze requests with these products');
System.debug('4. Run: scripts/TestFreezeManagement.apex');
