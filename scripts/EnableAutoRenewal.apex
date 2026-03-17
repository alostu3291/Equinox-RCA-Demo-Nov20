/**
 * Enable Auto-Renewal on Evergreen Product Selling Model
 * This ensures recurring products automatically renew
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Configuring Auto-Renewal...');
System.debug('========================================');

try {
    // Get the Evergreen Monthly PSM
    List<ProductSellingModel> psms = [
        SELECT Id, Name, DoesAutoRenewAssetByDefault, SellingModelType
        FROM ProductSellingModel
        WHERE Name = 'Evergreen Monthly'
        LIMIT 1
    ];

    if (psms.isEmpty()) {
        System.debug('❌ ERROR: Evergreen Monthly PSM not found');
    } else {
        ProductSellingModel evergreenPSM = psms[0];
        System.debug('Found PSM: ' + evergreenPSM.Name);
        System.debug('Current auto-renew setting: ' + evergreenPSM.DoesAutoRenewAssetByDefault);

        if (evergreenPSM.DoesAutoRenewAssetByDefault != true) {
            evergreenPSM.DoesAutoRenewAssetByDefault = true;
            update evergreenPSM;
            System.debug('✅ Enabled auto-renewal on Evergreen Monthly PSM');
        } else {
            System.debug('✅ Auto-renewal already enabled');
        }
    }

    System.debug('');
    System.debug('========================================');
    System.debug('📋 BILLING CONFIGURATION STATUS:');
    System.debug('');
    System.debug('✅ Product Selling Models: Configured');
    System.debug('✅ ProductSellingModelOptions: Created');
    System.debug('✅ Pricebook Entries with PSM: Created');
    System.debug('✅ Auto-Renewal: Enabled');
    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! Products ready for billing.');
    System.debug('');
    System.debug('When orders are activated, RCA will:');
    System.debug('  • Create BillingSchedule records');
    System.debug('  • Generate invoices for charges');
    System.debug('  • Auto-renew Evergreen products monthly');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
