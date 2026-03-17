/**
 * Create freeze request directly for testing
 */

String accountId = '001KZ00000LZUJfYAP';
String assetId = '02iKZ000000dJuUYAU'; // First Equinox Membership

System.debug('Creating test freeze request...');

List<FreezeRequestWizardController.FreezeRequestData> requests = new List<FreezeRequestWizardController.FreezeRequestData>();

FreezeRequestWizardController.FreezeRequestData req = new FreezeRequestWizardController.FreezeRequestData();
req.assetId = assetId;
req.accountId = accountId;
req.startDate = Date.today().addDays(7);
req.endDate = Date.today().addDays(37);
req.reasonCategory = 'Personal';
req.reasonNotes = 'Testing freeze creation via script';

requests.add(req);

try {
    List<String> result = FreezeRequestWizardController.createFreezeRequest(requests);

    System.debug('✅ Success! Created ' + result.size() + ' freeze request(s)');
    System.debug('FreezeRequest IDs: ' + result);

} catch (Exception e) {
    System.debug('❌ Error: ' + e.getMessage());
}
