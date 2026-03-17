/**
 * Check if Person Accounts are enabled
 */

System.debug('========================================');
System.debug('Checking Person Account Configuration...');
System.debug('========================================');

try {
    // Method 1: Check RecordType
    System.debug('\n--- Method 1: Query RecordType ---');
    List<RecordType> personRTs = [
        SELECT Id, Name, DeveloperName, IsPersonType
        FROM RecordType
        WHERE SObjectType = 'Account'
        AND IsPersonType = true
        LIMIT 1
    ];

    if (!personRTs.isEmpty()) {
        System.debug('✅ Person Account RecordType EXISTS');
        System.debug('   RecordType ID: ' + personRTs[0].Id);
        System.debug('   Name: ' + personRTs[0].Name);
        System.debug('   DeveloperName: ' + personRTs[0].DeveloperName);
    } else {
        System.debug('❌ No Person Account RecordType found');
        System.debug('   Person Accounts may not be enabled');
    }

    // Method 2: Check Schema
    System.debug('\n--- Method 2: Check Schema ---');
    Schema.DescribeSObjectResult accountDescribe = Account.SObjectType.getDescribe();
    Map<String, Schema.SObjectField> fields = accountDescribe.fields.getMap();

    if (fields.containsKey('IsPersonAccount')) {
        System.debug('✅ IsPersonAccount field exists');
    } else {
        System.debug('❌ IsPersonAccount field does NOT exist');
    }

    if (fields.containsKey('PersonEmail')) {
        System.debug('✅ PersonEmail field exists');
    } else {
        System.debug('❌ PersonEmail field does NOT exist');
    }

    if (fields.containsKey('PersonContactId')) {
        System.debug('✅ PersonContactId field exists');
    } else {
        System.debug('❌ PersonContactId field does NOT exist');
    }

    System.debug('\n========================================');
    System.debug('Summary:');
    if (!personRTs.isEmpty() && fields.containsKey('IsPersonAccount')) {
        System.debug('✅ Person Accounts ARE ENABLED');
    } else {
        System.debug('❌ Person Accounts ARE NOT ENABLED');
        System.debug('   Use Business Accounts instead');
    }
    System.debug('========================================');

} catch (Exception e) {
    System.debug('\n========================================');
    System.debug('❌ ERROR');
    System.debug('Message: ' + e.getMessage());
    System.debug('Type: ' + e.getTypeName());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('========================================');
}
