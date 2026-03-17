/**
 * Test FreezeRequestWizardController query for specific Account
 */

String accountId = '001KZ00000LZUJfYAP';

System.debug('Testing FreezeRequestWizardController.getAccountMemberships()');
System.debug('Account ID: ' + accountId);
System.debug('');

try {
    List<Asset> memberships = FreezeRequestWizardController.getAccountMemberships(accountId);

    System.debug('Found ' + memberships.size() + ' freeze-eligible memberships:');
    System.debug('');

    for (Asset asset : memberships) {
        System.debug('Asset: ' + asset.Name);
        System.debug('  ID: ' + asset.Id);
        System.debug('  Product: ' + asset.Product2.Name);
        System.debug('  Status: ' + asset.Status);
        System.debug('  Quantity: ' + asset.Quantity);
        System.debug('  CurrentQuantity: ' + asset.CurrentQuantity);
        System.debug('  CurrentMrr: ' + asset.CurrentMrr);
        System.debug('');
    }

    if (memberships.isEmpty()) {
        System.debug('⚠️  No memberships returned by controller');
        System.debug('Checking why...');
        System.debug('');

        // Direct query to see what's there
        List<Asset> allAssets = [
            SELECT Id, Name, Status, Quantity, CurrentQuantity, Product2.Name
            FROM Asset
            WHERE AccountId = :accountId
        ];

        System.debug('Total Assets for Account: ' + allAssets.size());
        for (Asset a : allAssets) {
            System.debug('  ' + a.Name + ' - CurrentQuantity: ' + a.CurrentQuantity);
        }
    }

} catch (Exception e) {
    System.debug('❌ Error: ' + e.getMessage());
    System.debug('Stack trace: ' + e.getStackTraceString());
}
