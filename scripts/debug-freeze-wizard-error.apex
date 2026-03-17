/**
 * Debug the exact error happening in the freeze wizard
 */

// Simulate exactly what the UI is doing
List<FreezeRequestWizardController.FreezeRequestData> requests = new List<FreezeRequestWizardController.FreezeRequestData>();

FreezeRequestWizardController.FreezeRequestData req = new FreezeRequestWizardController.FreezeRequestData();
req.assetId = '02iKZ000000dJuUYAU'; // One of the Equinox Memberships
req.accountId = '001KZ00000LZUJfYAP';
req.startDate = '2026-03-22'; // String format from UI
req.endDate = '2026-04-21';
req.reasonCategory = 'Personal';
req.reasonNotes = '';

requests.add(req);

System.debug('Testing freeze request creation...');
System.debug('Asset: ' + req.assetId);
System.debug('Account: ' + req.accountId);
System.debug('Start Date: ' + req.startDate);
System.debug('End Date: ' + req.endDate);

try {
    List<String> result = FreezeRequestWizardController.createFreezeRequest(requests);
    System.debug('✅ SUCCESS! Created: ' + result.size() + ' freeze request(s)');
    System.debug('IDs: ' + result);
} catch (Exception e) {
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Type: ' + e.getTypeName());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack: ' + e.getStackTraceString());
}
