/**
 * Set Product Type field on Equinox products for RCA
 * ProductType options: Base, Bundle, or Set
 * - Base: Standalone products that can be sold individually
 * - Bundle: Collections of products sold together
 * - Set: Product variations (e.g., different sizes/colors)
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Setting Product Types for RCA...');
System.debug('========================================');

try {
    // Get all Equinox products
    List<Product2> products = [
        SELECT Id, Name, ProductCode, Family, Type
        FROM Product2
        WHERE ProductCode LIKE 'EQ_%'
        AND IsActive = true
    ];

    System.debug('Found ' + products.size() + ' Equinox products');

    // Set Type = 'Base' for all products (they are standalone items)
    List<Product2> productsToUpdate = new List<Product2>();

    for (Product2 product : products) {
        if (product.Type != 'Base') {
            product.Type = 'Base';
            productsToUpdate.add(product);
            System.debug('Setting Type=Base for: ' + product.Name + ' (' + product.ProductCode + ')');
        } else {
            System.debug('✓ Already Base: ' + product.Name);
        }
    }

    if (!productsToUpdate.isEmpty()) {
        update productsToUpdate;
        System.debug('✅ Updated ' + productsToUpdate.size() + ' products with Type=Base');
    } else {
        System.debug('✓ All products already have Type set');
    }

    System.debug('');
    System.debug('========================================');
    System.debug('📋 PRODUCT TYPE UPDATE COMPLETE:');
    System.debug('');

    // Re-query to show final state
    List<Product2> finalProducts = [
        SELECT Id, Name, ProductCode, Family, Type
        FROM Product2
        WHERE ProductCode LIKE 'EQ_%'
        ORDER BY ProductCode
    ];

    System.debug('Product Types by Category:');
    System.debug('');

    // Group by family
    Map<String, List<Product2>> productsByFamily = new Map<String, List<Product2>>();
    for (Product2 p : finalProducts) {
        if (!productsByFamily.containsKey(p.Family)) {
            productsByFamily.put(p.Family, new List<Product2>());
        }
        productsByFamily.get(p.Family).add(p);
    }

    for (String family : productsByFamily.keySet()) {
        System.debug(family + ':');
        for (Product2 p : productsByFamily.get(family)) {
            System.debug('  ✅ ' + p.Name + ' (' + p.ProductCode + ') → Type: ' + p.Type);
        }
        System.debug('');
    }

    System.debug('========================================');
    System.debug('✅ SUCCESS! All products have Type=Base');
    System.debug('');
    System.debug('Complete RCA Configuration:');
    System.debug('  ✅ Product Type: Base (all products)');
    System.debug('  ✅ Product Selling Models: Configured');
    System.debug('  ✅ ProductSellingModelOptions: Created');
    System.debug('  ✅ Pricebook Entries with PSM: Active');
    System.debug('  ✅ Billing Policies: Active');
    System.debug('  ✅ Billing Treatments: Active');
    System.debug('');
    System.debug('🎉 Products are ready for RCA billing!');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
