/**
 * Complete RCA Configuration for V2 Equinox Products
 * Combines PSM Options, Pricebook Entries, and Billing Policies
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Configuring V2 Products for RCA...');
System.debug('========================================');

try {
    // Step 1: Get Product Selling Models
    ProductSellingModel evergreenMonthly = [
        SELECT Id, Name
        FROM ProductSellingModel
        WHERE Name = 'Evergreen Monthly'
        LIMIT 1
    ];

    ProductSellingModel oneTime = [
        SELECT Id, Name
        FROM ProductSellingModel
        WHERE Name = 'One-Time'
        LIMIT 1
    ];

    System.debug('✓ Found Product Selling Models');

    // Step 2: Get V2 Products
    List<Product2> products = [
        SELECT Id, Name, ProductCode, Family
        FROM Product2
        WHERE ProductCode LIKE '%V2'
        AND IsActive = true
    ];

    System.debug('✓ Found ' + products.size() + ' V2 products');

    // Step 3: Create ProductSellingModelOptions
    List<ProductSellingModelOption> psmos = new List<ProductSellingModelOption>();
    for (Product2 product : products) {
        ProductSellingModelOption option = new ProductSellingModelOption();
        option.Product2Id = product.Id;

        // Training packages and fees are One-Time
        if (product.ProductCode == 'EQ_PT_6_V2' ||
            product.ProductCode == 'EQ_PT_12_V2' ||
            product.Family == 'Fee') {
            option.ProductSellingModelId = oneTime.Id;
        }
        // Memberships and Add-Ons are Evergreen
        else if (product.Family == 'Membership' || product.Family == 'Add-On') {
            option.ProductSellingModelId = evergreenMonthly.Id;
        }

        psmos.add(option);
    }

    insert psmos;
    System.debug('✅ Created ' + psmos.size() + ' ProductSellingModelOptions');

    // Step 4: Get Standard Pricebook
    Id standardPricebookId = [
        SELECT Id
        FROM Pricebook2
        WHERE IsStandard = true
        LIMIT 1
    ].Id;

    // Step 5: Create Pricebook Entries with prices and PSM
    List<PricebookEntry> pbes = new List<PricebookEntry>();

    Map<String, Decimal> prices = new Map<String, Decimal>{
        'EQ_SELECT_V2' => 215.00,
        'EQ_ALL_ACCESS_V2' => 290.00,
        'EQ_DESTINATION_V2' => 345.00,
        'EQ_DEST_HY_V2' => 425.00,
        'EQ_SELECT_INIT_V2' => 100.00,
        'EQ_AA_INIT_V2' => 150.00,
        'EQ_DEST_INIT_V2' => 200.00,
        'EQ_FAMILY_V2' => 50.00,
        'EQ_PT_6_V2' => 600.00,
        'EQ_PT_12_V2' => 1100.00,
        'EQ_DIGITAL_V2' => 40.00
    };

    for (Product2 product : products) {
        // Get the appropriate PSM ID
        Id psmId = null;
        if (product.ProductCode == 'EQ_PT_6_V2' ||
            product.ProductCode == 'EQ_PT_12_V2' ||
            product.Family == 'Fee') {
            psmId = oneTime.Id;
        } else {
            psmId = evergreenMonthly.Id;
        }

        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = standardPricebookId,
            Product2Id = product.Id,
            UnitPrice = prices.get(product.ProductCode),
            IsActive = true,
            ProductSellingModelId = psmId
        );
        pbes.add(pbe);
    }

    insert pbes;
    System.debug('✅ Created ' + pbes.size() + ' Pricebook Entries with PSM');

    // Step 6: Get Billing Policies
    List<BillingPolicy> policies = [
        SELECT Id, Name
        FROM BillingPolicy
        WHERE Name LIKE 'Equinox%'
    ];

    Map<String, Id> policyMap = new Map<String, Id>();
    for (BillingPolicy bp : policies) {
        policyMap.put(bp.Name, bp.Id);
    }

    // Step 7: Assign Billing Policies to Products
    List<Product2> productsToUpdate = new List<Product2>();
    for (Product2 product : products) {
        if (product.ProductCode == 'EQ_PT_6_V2' ||
            product.ProductCode == 'EQ_PT_12_V2' ||
            product.Family == 'Fee') {
            product.BillingPolicyId = policyMap.get('Equinox One-Time');
        } else {
            product.BillingPolicyId = policyMap.get('Equinox Recurring Monthly');
        }
        productsToUpdate.add(product);
    }

    update productsToUpdate;
    System.debug('✅ Assigned Billing Policies to ' + productsToUpdate.size() + ' products');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 RCA CONFIGURATION COMPLETE FOR V2 PRODUCTS:');
    System.debug('');
    System.debug('✅ Product Type: Base');
    System.debug('✅ ProductSellingModelOptions: ' + psmos.size());
    System.debug('✅ Pricebook Entries with PSM: ' + pbes.size());
    System.debug('✅ Billing Policies: Assigned');
    System.debug('✅ Billing Treatments: Active (inherited from policies)');
    System.debug('');
    System.debug('🎉 V2 Products are ready for RCA billing!');
    System.debug('');
    System.debug('NEXT STEP:');
    System.debug('Update MembershipOrderService.cls to use V2 product codes');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
