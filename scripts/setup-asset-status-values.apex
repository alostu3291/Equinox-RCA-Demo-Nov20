/**
 * Script to verify and guide Asset Status picklist setup
 *
 * Run this to check if freeze status values exist
 */

// Check if freeze status values are available
Map<String, Schema.PicklistEntry> statusMap = new Map<String, Schema.PicklistEntry>();
for (Schema.PicklistEntry entry : Asset.Status.getDescribe().getPicklistValues()) {
    statusMap.put(entry.getValue(), entry);
}

List<String> requiredValues = new List<String>{
    'Freeze_Pending',
    'Frozen',
    'Active'
};

Boolean allValuesExist = true;
System.debug('=== Asset Status Picklist Check ===');

for (String value : requiredValues) {
    if (statusMap.containsKey(value)) {
        System.debug('✅ ' + value + ' - EXISTS');
    } else {
        System.debug('❌ ' + value + ' - MISSING');
        allValuesExist = false;
    }
}

if (allValuesExist) {
    System.debug('\n✅ All required status values exist!');
    System.debug('Your freeze management system is ready to use.');
} else {
    System.debug('\n⚠️ MANUAL STEPS REQUIRED:');
    System.debug('1. Go to Setup');
    System.debug('2. Object Manager → Asset');
    System.debug('3. Fields & Relationships → Status');
    System.debug('4. Click "New" to add picklist values:');
    System.debug('   - Freeze_Pending');
    System.debug('   - Frozen');
    System.debug('5. Make sure "Active" status exists (standard value)');
}

// Test creating a record with the status
try {
    Asset testAsset = [SELECT Id, Status FROM Asset LIMIT 1];
    System.debug('\nCurrent Asset Status: ' + testAsset.Status);
    System.debug('Status field is accessible.');
} catch (Exception e) {
    System.debug('\n⚠️ Could not query Asset: ' + e.getMessage());
}
