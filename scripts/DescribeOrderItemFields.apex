/**
 * Describe OrderItem fields to see what's available
 */

System.debug('========================================');
System.debug('OrderItem Fields...');
System.debug('========================================');

Schema.DescribeSObjectResult orderItemDescribe = OrderItem.SObjectType.getDescribe();
Map<String, Schema.SObjectField> fields = orderItemDescribe.fields.getMap();

System.debug('\nSearching for billing/frequency/period fields:');
for (String fieldName : fields.keySet()) {
    String lowerName = fieldName.toLowerCase();
    if (lowerName.contains('billing') ||
        lowerName.contains('frequency') ||
        lowerName.contains('period') ||
        lowerName.contains('service') ||
        lowerName.contains('end')) {

        Schema.DescribeFieldResult fieldDescribe = fields.get(fieldName).getDescribe();
        System.debug('  ' + fieldDescribe.getName() + ' (' + fieldDescribe.getLabel() + ') - ' + fieldDescribe.getType());
    }
}

System.debug('\n========================================');
