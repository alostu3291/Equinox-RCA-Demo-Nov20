/**
 * Create NEW Equinox Products with Type='Base' for RCA
 * Using new product codes since old products are locked by activated orders
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Creating NEW Equinox Products with Type=Base...');
System.debug('========================================');

try {
    // Create new products with Type='Base' and V2 product codes
    List<Product2> newProducts = new List<Product2>();

    // Memberships
    newProducts.add(new Product2(
        Name = 'Select Membership',
        ProductCode = 'EQ_SELECT_V2',
        Description = 'Access to your home club with over 130 fitness classes per month',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'All Access Membership',
        ProductCode = 'EQ_ALL_ACCESS_V2',
        Description = 'Access to all Equinox clubs nationwide plus premium amenities',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Destination Membership',
        ProductCode = 'EQ_DESTINATION_V2',
        Description = 'All Access plus exclusive access to luxury destination clubs',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Destination + HY Membership',
        ProductCode = 'EQ_DEST_HY_V2',
        Description = 'Destination access plus Hudson Yards exclusive amenities',
        Family = 'Membership',
        IsActive = true,
        Type = 'Base'
    ));

    // Initiation Fees
    newProducts.add(new Product2(
        Name = 'Select Initiation Fee',
        ProductCode = 'EQ_SELECT_INIT_V2',
        Description = 'One-time initiation fee for Select membership',
        Family = 'Fee',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'All Access Initiation Fee',
        ProductCode = 'EQ_AA_INIT_V2',
        Description = 'One-time initiation fee for All Access membership',
        Family = 'Fee',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Destination Initiation Fee',
        ProductCode = 'EQ_DEST_INIT_V2',
        Description = 'One-time initiation fee for Destination membership',
        Family = 'Fee',
        IsActive = true,
        Type = 'Base'
    ));

    // Add-Ons
    newProducts.add(new Product2(
        Name = 'Family Add-On',
        ProductCode = 'EQ_FAMILY_V2',
        Description = 'Add a family member to your membership',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Personal Training (6 sessions)',
        ProductCode = 'EQ_PT_6_V2',
        Description = 'Six personal training sessions with certified trainer',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Personal Training (12 sessions)',
        ProductCode = 'EQ_PT_12_V2',
        Description = 'Twelve personal training sessions with certified trainer',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    newProducts.add(new Product2(
        Name = 'Equinox+ Digital',
        ProductCode = 'EQ_DIGITAL_V2',
        Description = 'Access to Equinox+ digital fitness platform',
        Family = 'Add-On',
        IsActive = true,
        Type = 'Base'
    ));

    insert newProducts;
    System.debug('✅ Created ' + newProducts.size() + ' products with Type=Base');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 PRODUCTS CREATED SUCCESSFULLY:');
    System.debug('');

    for (Product2 p : newProducts) {
        System.debug('✅ ' + p.Name + ' (' + p.ProductCode + ') → Type: ' + p.Type);
    }

    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! Products created with Type=Base');
    System.debug('');
    System.debug('NEXT STEPS:');
    System.debug('1. Run CreateProductSellingModelOptions.apex (use EQ_%_V2)');
    System.debug('2. Run CreatePricebookEntries.apex (use EQ_%_V2)');
    System.debug('3. Run AssignBillingPoliciesToProducts.apex (use EQ_%_V2)');
    System.debug('4. Update MembershipOrderService.cls product code mappings');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
