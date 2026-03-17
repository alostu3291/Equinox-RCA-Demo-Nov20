/**
 * Test EXACTLY what the LWC is doing
 */

System.debug('=== TESTING EXACT LWC CALL ===');

// Create the wrapper object exactly as LWC does
FreezeRequestWizardController.FreezeRequestData req = new FreezeRequestWizardController.FreezeRequestData();
req.assetId = '02iKZ000000dJuUYAU';
req.accountId = '001KZ00000LZUJfYAP';
req.startDate = '2026-03-22';  // String format from LWC
req.endDate = '2026-04-21';
req.reasonCategory = 'Personal';
req.reasonNotes = '';

List<FreezeRequestWizardController.FreezeRequestData> requests = new List<FreezeRequestWizardController.FreezeRequestData>();
requests.add(req);

System.debug('Request object created: ' + JSON.serialize(req));

try {
    System.debug('Calling createFreezeRequest...');
    List<String> result = FreezeRequestWizardController.createFreezeRequest(requests);

    System.debug('✅ SUCCESS!');
    System.debug('Result: ' + result);
    System.debug('Created ' + result.size() + ' freeze requests');

} catch (Exception e) {
    System.debug('❌ EXCEPTION CAUGHT');
    System.debug('Type: ' + e.getTypeName());
    System.debug('Message: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Cause: ' + e.getCause());
    System.debug('Stack Trace:');
    System.debug(e.getStackTraceString());
}

System.debug('=== TEST COMPLETE ===');
