/**
 * Test if we can create ApplicationUsageAssignment records
 * This is required for RCA order assetization
 */

System.debug('Testing ApplicationUsageAssignment creation...');

// Get the most recent order
List<Order> orders = [
    SELECT Id, OrderNumber, Status
    FROM Order
    WHERE Status = 'Activated'
    ORDER BY CreatedDate DESC
    LIMIT 1
];

if (orders.isEmpty()) {
    System.debug('No activated orders found');
} else {
    Order testOrder = orders[0];
    System.debug('Testing with Order: ' + testOrder.OrderNumber + ' (' + testOrder.Id + ')');

    // Try to create ApplicationUsageAssignment
    try {
        SObject appUsageAssignment = (SObject) Type.forName('ApplicationUsageAssignment').newInstance();
        appUsageAssignment.put('RecordId', testOrder.Id);
        appUsageAssignment.put('AppUsageType', 'RevenueLifecycleManagement');

        insert appUsageAssignment;
        System.debug('✅ Successfully created ApplicationUsageAssignment: ' + appUsageAssignment.Id);
    } catch (Exception e) {
        System.debug('❌ Failed to create ApplicationUsageAssignment');
        System.debug('   Error: ' + e.getMessage());
        System.debug('   Type: ' + e.getTypeName());
    }
}
