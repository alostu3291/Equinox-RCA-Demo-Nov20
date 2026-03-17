/**
 * Create ProductSellingModelOption records to link products to selling models
 * Then recreate Pricebook Entries with PSM references
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Creating Product Selling Model Options...');
System.debug('========================================');

try {
    // 1. Get Product Selling Models
    Map<String, ProductSellingModel> psmMap = new Map<String, ProductSellingModel>();

    for (ProductSellingModel psm : [
        SELECT Id, Name, SellingModelType, PricingTermUnit, PricingTerm
        FROM ProductSellingModel
    ]) {
        psmMap.put(psm.Name, psm);
        System.debug('Found PSM: ' + psm.Name + ' (' + psm.SellingModelType + ')');
    }

    ProductSellingModel evergreenMonthly = psmMap.get('Evergreen Monthly');
    ProductSellingModel oneTime = psmMap.get('One-Time');

    if (evergreenMonthly == null || oneTime == null) {
        throw new AuraHandledException('Required Product Selling Models not found');
    }

    System.debug('Evergreen Monthly PSM: ' + evergreenMonthly.Id);
    System.debug('One-Time PSM: ' + oneTime.Id);

    // 2. Get all Equinox products
    List<Product2> products = [
        SELECT Id, Name, ProductCode, Family
        FROM Product2
        WHERE ProductCode LIKE 'EQ_%'
        AND IsActive = true
    ];

    System.debug('Found ' + products.size() + ' Equinox products');

    // 3. Build map of product code to product
    Map<String, Product2> productMap = new Map<String, Product2>();
    for (Product2 p : products) {
        productMap.put(p.ProductCode, p);
    }

    // 4. Delete existing ProductSellingModelOption records
    List<ProductSellingModelOption> existingOptions = [
        SELECT Id
        FROM ProductSellingModelOption
        WHERE Product2Id IN :products
    ];

    if (!existingOptions.isEmpty()) {
        delete existingOptions;
        System.debug('Deleted ' + existingOptions.size() + ' existing PSM options');
    }

    // 5. Create ProductSellingModelOption records
    List<ProductSellingModelOption> options = new List<ProductSellingModelOption>();

    for (Product2 product : products) {
        ProductSellingModelOption option = new ProductSellingModelOption();
        option.Product2Id = product.Id;
        option.IsDefault = true;

        // Check if it's a PT package (one-time purchase)
        if (product.ProductCode == 'EQ_PT_6' || product.ProductCode == 'EQ_PT_12' || product.Family == 'Fee') {
            // One-time products
            option.ProductSellingModelId = oneTime.Id;
            System.debug('Creating One-Time option for: ' + product.Name);
        } else if (product.Family == 'Membership' || product.Family == 'Add-On') {
            // Recurring monthly products
            option.ProductSellingModelId = evergreenMonthly.Id;
            System.debug('Creating Evergreen Monthly option for: ' + product.Name);
        }

        options.add(option);
    }

    insert options;
    System.debug('✅ Created ' + options.size() + ' ProductSellingModelOption records');

    // 6. Get Standard Pricebook
    Id standardPricebookId = Test.isRunningTest() ? Test.getStandardPricebookId() :
        [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;

    // 7. Delete existing pricebook entries
    List<PricebookEntry> existingEntries = [
        SELECT Id
        FROM PricebookEntry
        WHERE Product2Id IN :products
        AND Pricebook2Id = :standardPricebookId
    ];

    if (!existingEntries.isEmpty()) {
        delete existingEntries;
        System.debug('Deleted ' + existingEntries.size() + ' old pricebook entries');
    }

    // 8. Create new pricebook entries WITH PSM
    List<PricebookEntry> newEntries = new List<PricebookEntry>();

    // Membership Tiers - Monthly Pricing (Evergreen)
    if (productMap.containsKey('EQ_SELECT')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_SELECT').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = evergreenMonthly.Id,
            UnitPrice = 215,
            IsActive = true
        ));
    }

    if (productMap.containsKey('EQ_ALL_ACCESS')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_ALL_ACCESS').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = evergreenMonthly.Id,
            UnitPrice = 290,
            IsActive = true
        ));
    }

    if (productMap.containsKey('EQ_DESTINATION')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_DESTINATION').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = evergreenMonthly.Id,
            UnitPrice = 345,
            IsActive = true
        ));
    }

    if (productMap.containsKey('EQ_DEST_HY')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_DEST_HY').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = evergreenMonthly.Id,
            UnitPrice = 425,
            IsActive = true
        ));
    }

    // Initiation Fees - One-Time
    if (productMap.containsKey('EQ_SELECT_INIT')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_SELECT_INIT').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = oneTime.Id,
            UnitPrice = 100,
            IsActive = true
        ));
    }

    if (productMap.containsKey('EQ_AA_INIT')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_AA_INIT').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = oneTime.Id,
            UnitPrice = 150,
            IsActive = true
        ));
    }

    if (productMap.containsKey('EQ_DEST_INIT')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_DEST_INIT').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = oneTime.Id,
            UnitPrice = 200,
            IsActive = true
        ));
    }

    // Add-Ons (Monthly Recurring)
    if (productMap.containsKey('EQ_FAMILY')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_FAMILY').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = evergreenMonthly.Id,
            UnitPrice = 50,
            IsActive = true
        ));
    }

    // Add-Ons (One-Time)
    if (productMap.containsKey('EQ_PT_6')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_PT_6').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = oneTime.Id,
            UnitPrice = 600,
            IsActive = true
        ));
    }

    if (productMap.containsKey('EQ_PT_12')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_PT_12').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = oneTime.Id,
            UnitPrice = 1100,
            IsActive = true
        ));
    }

    if (productMap.containsKey('EQ_DIGITAL')) {
        newEntries.add(new PricebookEntry(
            Product2Id = productMap.get('EQ_DIGITAL').Id,
            Pricebook2Id = standardPricebookId,
            ProductSellingModelId = evergreenMonthly.Id,
            UnitPrice = 40,
            IsActive = true
        ));
    }

    // Insert new entries
    insert newEntries;
    System.debug('✅ Created ' + newEntries.size() + ' new pricebook entries with PSM');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 SUMMARY:');
    System.debug('');
    System.debug('EVERGREEN MONTHLY (Recurring):');
    System.debug('  • Select Membership: $215/month');
    System.debug('  • All Access Membership: $290/month');
    System.debug('  • Destination Membership: $345/month');
    System.debug('  • Destination + HY Membership: $425/month');
    System.debug('  • Family Add-On: $50/month');
    System.debug('  • Equinox+ Digital: $40/month');
    System.debug('');
    System.debug('ONE-TIME (Non-Recurring):');
    System.debug('  • Select Initiation Fee: $100');
    System.debug('  • All Access Initiation Fee: $150');
    System.debug('  • Destination Initiation Fee: $200');
    System.debug('  • Personal Training (6 sessions): $600');
    System.debug('  • Personal Training (12 sessions): $1,100');
    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! Products linked to PSM via options.');
    System.debug('✅ Pricebook entries created with PSM.');
    System.debug('Ready to create orders with RCA!');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
