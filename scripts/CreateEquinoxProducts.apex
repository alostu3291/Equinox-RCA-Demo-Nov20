/**
 * Create Equinox Membership Products
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Creating Equinox Membership Products...');
System.debug('========================================');

try {
    // Get Standard Pricebook
    Id standardPricebookId = Test.isRunningTest() ? Test.getStandardPricebookId() :
        [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;

    System.debug('Standard Pricebook: ' + standardPricebookId);

    List<Product2> productsToCreate = new List<Product2>();

    // ==================== MEMBERSHIP TIERS ====================

    // 1. Select Membership
    Product2 selectMembership = new Product2(
        Name = 'Select Membership',
        ProductCode = 'EQ_SELECT',
        Description = 'Access to your home club with group fitness classes and locker room amenities',
        Family = 'Membership',
        IsActive = true
    );
    productsToCreate.add(selectMembership);

    // 2. All Access Membership
    Product2 allAccessMembership = new Product2(
        Name = 'All Access Membership',
        ProductCode = 'EQ_ALL_ACCESS',
        Description = 'Access to all Equinox locations with premium group fitness classes and spa services',
        Family = 'Membership',
        IsActive = true
    );
    productsToCreate.add(allAccessMembership);

    // 3. Destination Membership
    Product2 destinationMembership = new Product2(
        Name = 'Destination Membership',
        ProductCode = 'EQ_DESTINATION',
        Description = 'All Access benefits plus Destination clubs, enhanced spa services, and unlimited guest privileges',
        Family = 'Membership',
        IsActive = true
    );
    productsToCreate.add(destinationMembership);

    // 4. Destination + HY Membership
    Product2 destinationHYMembership = new Product2(
        Name = 'Destination + HY Membership',
        ProductCode = 'EQ_DEST_HY',
        Description = 'All Destination benefits plus Hudson Yards access, VIP concierge, and exclusive member events',
        Family = 'Membership',
        IsActive = true
    );
    productsToCreate.add(destinationHYMembership);

    // ==================== INITIATION FEES ====================

    // 5. Select Initiation Fee
    Product2 selectInitiation = new Product2(
        Name = 'Select Initiation Fee',
        ProductCode = 'EQ_SELECT_INIT',
        Description = 'One-time initiation fee for Select membership',
        Family = 'Fee',
        IsActive = true
    );
    productsToCreate.add(selectInitiation);

    // 6. All Access Initiation Fee
    Product2 allAccessInitiation = new Product2(
        Name = 'All Access Initiation Fee',
        ProductCode = 'EQ_AA_INIT',
        Description = 'One-time initiation fee for All Access membership',
        Family = 'Fee',
        IsActive = true
    );
    productsToCreate.add(allAccessInitiation);

    // 7. Destination Initiation Fee
    Product2 destinationInitiation = new Product2(
        Name = 'Destination Initiation Fee',
        ProductCode = 'EQ_DEST_INIT',
        Description = 'One-time initiation fee for Destination membership',
        Family = 'Fee',
        IsActive = true
    );
    productsToCreate.add(destinationInitiation);

    // ==================== ADD-ONS ====================

    // 8. Family Add-On
    Product2 familyAddon = new Product2(
        Name = 'Family Add-On',
        ProductCode = 'EQ_FAMILY',
        Description = 'Add family member to your membership',
        Family = 'Add-On',
        IsActive = true
    );
    productsToCreate.add(familyAddon);

    // 9. Personal Training (6 sessions)
    Product2 pt6 = new Product2(
        Name = 'Personal Training (6 sessions)',
        ProductCode = 'EQ_PT_6',
        Description = 'Package of 6 personal training sessions',
        Family = 'Add-On',
        IsActive = true
    );
    productsToCreate.add(pt6);

    // 10. Personal Training (12 sessions)
    Product2 pt12 = new Product2(
        Name = 'Personal Training (12 sessions)',
        ProductCode = 'EQ_PT_12',
        Description = 'Package of 12 personal training sessions',
        Family = 'Add-On',
        IsActive = true
    );
    productsToCreate.add(pt12);

    // 11. Equinox+ Digital
    Product2 digitalAddon = new Product2(
        Name = 'Equinox+ Digital',
        ProductCode = 'EQ_DIGITAL',
        Description = 'Access to Equinox+ digital fitness platform',
        Family = 'Add-On',
        IsActive = true
    );
    productsToCreate.add(digitalAddon);

    // Insert all products
    insert productsToCreate;

    System.debug('');
    System.debug('✅ Created ' + productsToCreate.size() + ' Products:');
    for (Product2 p : productsToCreate) {
        System.debug('  ✓ ' + p.Name + ' (' + p.ProductCode + ')');
    }

    // ==================== CREATE PRICEBOOK ENTRIES ====================

    List<PricebookEntry> pricebookEntries = new List<PricebookEntry>();

    // Membership Tiers - Monthly Pricing
    pricebookEntries.add(new PricebookEntry(
        Product2Id = selectMembership.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 215,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = allAccessMembership.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 290,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = destinationMembership.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 345,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = destinationHYMembership.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 425,
        IsActive = true
    ));

    // Initiation Fees
    pricebookEntries.add(new PricebookEntry(
        Product2Id = selectInitiation.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 100,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = allAccessInitiation.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 150,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = destinationInitiation.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 200,
        IsActive = true
    ));

    // Add-Ons
    pricebookEntries.add(new PricebookEntry(
        Product2Id = familyAddon.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 50,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = pt6.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 600,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = pt12.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 1100,
        IsActive = true
    ));

    pricebookEntries.add(new PricebookEntry(
        Product2Id = digitalAddon.Id,
        Pricebook2Id = standardPricebookId,
        UnitPrice = 40,
        IsActive = true
    ));

    // Insert pricebook entries
    insert pricebookEntries;

    System.debug('');
    System.debug('✅ Created ' + pricebookEntries.size() + ' Pricebook Entries');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 PRODUCT SUMMARY:');
    System.debug('');
    System.debug('MEMBERSHIP TIERS:');
    System.debug('  Select Membership: $215/month + $100 initiation');
    System.debug('  All Access Membership: $290/month + $150 initiation');
    System.debug('  Destination Membership: $345/month + $200 initiation');
    System.debug('  Destination + HY Membership: $425/month (no initiation fee)');
    System.debug('');
    System.debug('ADD-ONS:');
    System.debug('  Family Add-On: $50/month');
    System.debug('  Personal Training (6 sessions): $600 one-time');
    System.debug('  Personal Training (12 sessions): $1,100 one-time');
    System.debug('  Equinox+ Digital: $40/month');
    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! All products created.');
    System.debug('');
    System.debug('📋 NEXT STEPS:');
    System.debug('1. Products are ready to use in membershipSelector');
    System.debug('2. Update LWC to reference these product codes');
    System.debug('3. Test the complete order flow');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
