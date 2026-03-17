/**
 * Temporary fix: Switch V2 products from Evergreen Monthly to One-Time PSM
 * This unblocks order testing while Evergreen PSM anniversary boundary is configured
 *
 * Run this to enable order testing, then switch back after configuring Evergreen PSM
 */

System.debug('========================================');
System.debug('Switching V2 Products to One-Time PSM...');
System.debug('========================================');

try {
    // Get One-Time PSM
    ProductSellingModel oneTimePSM = [
        SELECT Id, Name
        FROM ProductSellingModel
        WHERE Name = 'One-Time'
        LIMIT 1
    ];
    System.debug('✅ Found One-Time PSM: ' + oneTimePSM.Id);

    // Get all V2 product PSM options
    List<ProductSellingModelOption> psmos = [
        SELECT Id, Product2.Name, Product2.ProductCode,
               ProductSellingModelId, ProductSellingModel.Name
        FROM ProductSellingModelOption
        WHERE Product2.ProductCode LIKE '%_V2'
        AND Product2.Family IN ('Membership', 'Add-On')
    ];

    System.debug('\n📦 Found ' + psmos.size() + ' V2 products:');
    for (ProductSellingModelOption psmo : psmos) {
        System.debug('  - ' + psmo.Product2.Name + ' (' + psmo.Product2.ProductCode + ')');
        System.debug('    Current PSM: ' + psmo.ProductSellingModel.Name);
    }

    // Update to One-Time PSM
    System.debug('\n🔄 Updating to One-Time PSM...');
    for (ProductSellingModelOption psmo : psmos) {
        psmo.ProductSellingModelId = oneTimePSM.Id;
    }

    update psmos;
    System.debug('✅ Updated ' + psmos.size() + ' products to One-Time PSM');

    // Verify update
    System.debug('\n✓ Verification:');
    List<ProductSellingModelOption> verifyPsmos = [
        SELECT Id, Product2.Name, ProductSellingModel.Name
        FROM ProductSellingModelOption
        WHERE Product2.ProductCode LIKE '%_V2'
        AND Product2.Family IN ('Membership', 'Add-On')
    ];

    for (ProductSellingModelOption psmo : verifyPsmos) {
        System.debug('  ✓ ' + psmo.Product2.Name + ' → ' + psmo.ProductSellingModel.Name);
    }

    System.debug('\n========================================');
    System.debug('✅ SUCCESS! Products now use One-Time PSM');
    System.debug('========================================');
    System.debug('\nNext Steps:');
    System.debug('1. Run TestPlaceOrderAPI.apex to test order creation');
    System.debug('2. Should now succeed without anniversary boundary error');
    System.debug('3. After verifying orders work, configure Evergreen PSM');
    System.debug('4. Run SwitchToEvergreenPSM.apex to switch back');

} catch (Exception e) {
    System.debug('\n========================================');
    System.debug('❌ ERROR');
    System.debug('Message: ' + e.getMessage());
    System.debug('Type: ' + e.getTypeName());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack: ' + e.getStackTraceString());
    System.debug('========================================');
}
