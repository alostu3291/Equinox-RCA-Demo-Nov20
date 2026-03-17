/**
 * Recreate Equinox Products with Type='Base' for RCA
 * The Type field must be set on creation and cannot be changed after
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Recreating Equinox Products with Type=Base...');
System.debug('========================================');

try {
    // Step 1: Get all existing Equinox products to preserve their IDs and relationships
    List<Product2> existingProducts = [
        SELECT Id, Name, ProductCode, Description, Family, IsActive
        FROM Product2
        WHERE ProductCode LIKE 'EQ_%'
    ];

    System.debug('Found ' + existingProducts.size() + ' existing Equinox products');

    // Step 2: Delete existing PricebookEntries FIRST (required before deleting PSMOs)
    List<PricebookEntry> pbes = [
        SELECT Id
        FROM PricebookEntry
        WHERE Product2Id IN :existingProducts
    ];
    if (!pbes.isEmpty()) {
        delete pbes;
        System.debug('✅ Deleted ' + pbes.size() + ' PricebookEntries');
    }

    // Step 3: Delete existing ProductSellingModelOptions (junction records)
    List<ProductSellingModelOption> psmos = [
        SELECT Id
        FROM ProductSellingModelOption
        WHERE Product2Id IN :existingProducts
    ];
    if (!psmos.isEmpty()) {
        delete psmos;
        System.debug('✅ Deleted ' + psmos.size() + ' ProductSellingModelOptions');
    }

    // Step 4: Delete existing products
    delete existingProducts;
    System.debug('✅ Deleted ' + existingProducts.size() + ' products');

    System.debug('');
    System.debug('Creating new products with Type=Base...');
    System.debug('');

    // Step 5: Create new products with Type='Base'
    List<Product2> newProducts = new List<Product2>();

    // Memberships
    newProducts.add(new Product2(
        Name = 'Select Membership',
        ProductCode = 'EQ_SELECT',
        Description = 'Access to your home club with over 130 fitness classes per month',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'All Access Membership',
        ProductCode = 'EQ_ALL_ACCESS',
        Description = 'Access to all Equinox clubs nationwide plus premium amenities',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Destination Membership',
        ProductCode = 'EQ_DESTINATION',
        Description = 'All Access plus exclusive access to luxury destination clubs',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Destination + HY Membership',
        ProductCode = 'EQ_DEST_HY',
        Description = 'Destination access plus Hudson Yards exclusive amenities',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    // Initiation Fees
    newProducts.add(new Product2(
        Name = 'Select Initiation Fee',
        ProductCode = 'EQ_SELECT_INIT',
        Description = 'One-time initiation fee for Select membership',
        Family = 'Fee',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'All Access Initiation Fee',
        ProductCode = 'EQ_AA_INIT',
        Description = 'One-time initiation fee for All Access membership',
        Family = 'Fee',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Destination Initiation Fee',
        ProductCode = 'EQ_DEST_INIT',
        Description = 'One-time initiation fee for Destination membership',
        Family = 'Fee',
        IsActive = true,
        Type = 'Base'
    ));

    // Add-Ons
    newProducts.add(new Product2(
        Name = 'Family Add-On',
        ProductCode = 'EQ_FAMILY',
        Description = 'Add a family member to your membership',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Personal Training (6 sessions)',
        ProductCode = 'EQ_PT_6',
        Description = 'Six personal training sessions with certified trainer',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Personal Training (12 sessions)',
        ProductCode = 'EQ_PT_12',
        Description = 'Twelve personal training sessions with certified trainer',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Equinox+ Digital',
        ProductCode = 'EQ_DIGITAL',
        Description = 'Access to Equinox+ digital fitness platform',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    insert newProducts;
    System.debug('✅ Created ' + newProducts.size() + ' products with Type=Base');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 PRODUCTS RECREATED SUCCESSFULLY:');
    System.debug('');

    for (Product2 p : newProducts) {
        System.debug('✅ ' + p.Name + ' (' + p.ProductCode + ') → Type: Base');
    }

    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! Products recreated with Type=Base');
    System.debug('');
    System.debug('NEXT STEPS:');
    System.debug('1. Run CreateProductSellingModelOptions.apex');
    System.debug('2. Run CreatePricebookEntries.apex');
    System.debug('3. Run AssignBillingPoliciesToProducts.apex');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
