/**
 * Debug script to investigate CorporateAccount__c field issue
 */

System.debug('========================================');
System.debug('Investigating CorporateAccount__c field...');
System.debug('========================================');

try {
    // Get test account
    Account testAccount = [SELECT Id FROM Account LIMIT 1];
    System.debug('Test Account: ' + testAccount.Id);

    // Describe Account to see if CorporateAccount__c exists
    Schema.DescribeSObjectResult describe = Account.SObjectType.getDescribe();
    Map<String, Schema.SObjectField> fields = describe.fields.getMap();

    if (fields.containsKey('CorporateAccount__c')) {
        System.debug('✓ CorporateAccount__c field EXISTS on Account');

        Schema.SObjectField field = fields.get('CorporateAccount__c');
        Schema.DescribeFieldResult fieldDescribe = field.getDescribe();

        System.debug('  Field Type: ' + fieldDescribe.getType());
        System.debug('  Label: ' + fieldDescribe.getLabel());
        System.debug('  Reference To: ' + fieldDescribe.getReferenceTo());

        // Try to query the field value
        List<Account> accts = Database.query('SELECT Id, CorporateAccount__c FROM Account WHERE Id = :testAccount.Id LIMIT 1');
        if (!accts.isEmpty()) {
            System.debug('  Value: ' + accts[0].get('CorporateAccount__c'));
        }
    } else {
        System.debug('❌ CorporateAccount__c field DOES NOT exist on Account');
    }

    System.debug('\n========================================');
    System.debug('Done');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('\n========================================');
    System.debug('❌ ERROR');
    System.debug('Message: ' + e.getMessage());
    System.debug('Type: ' + e.getTypeName());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('========================================');
}
