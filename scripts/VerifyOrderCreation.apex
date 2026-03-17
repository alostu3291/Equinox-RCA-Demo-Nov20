/**
 * Verify if the order was actually created despite the error
 */

System.debug('========================================');
System.debug('Checking Order Creation...');
System.debug('========================================');

try {
    // Query for recent orders
    List<Order> orders = [
        SELECT Id, OrderNumber, Status, TotalAmount,
               EffectiveDate, CreatedDate,
               (SELECT Id, Product2.Name, UnitPrice, Quantity, ServiceDate,
                        PeriodBoundary, BillingFrequency2
                FROM OrderItems)
        FROM Order
        WHERE CreatedDate = TODAY
        ORDER BY CreatedDate DESC
        LIMIT 5
    ];

    System.debug('\n📦 Found ' + orders.size() + ' orders created today:');
    for (Order ord : orders) {
        System.debug('\n-------------------');
        System.debug('Order: ' + ord.OrderNumber + ' (' + ord.Id + ')');
        System.debug('Status: ' + ord.Status);
        System.debug('Effective Date: ' + ord.EffectiveDate);
        System.debug('Total: $' + ord.TotalAmount);
        System.debug('Items: ' + ord.OrderItems.size());

        for (OrderItem item : ord.OrderItems) {
            System.debug('  - ' + item.Product2.Name);
            System.debug('    $' + item.UnitPrice + ' x ' + item.Quantity);
            System.debug('    ServiceDate: ' + item.ServiceDate);
            System.debug('    PeriodBoundary: ' + item.PeriodBoundary);
            System.debug('    BillingFrequency2: ' + item.BillingFrequency2);
        }
    }

    // Check for AppUsageAssignment
    if (!orders.isEmpty()) {
        System.debug('\n🔍 Checking AppUsageAssignment for latest order...');
        Id latestOrderId = orders[0].Id;

        List<AppUsageAssignment> assignments = [
            SELECT Id, RecordId, AppUsageType, CreatedDate
            FROM AppUsageAssignment
            WHERE RecordId = :latestOrderId
        ];

        if (!assignments.isEmpty()) {
            System.debug('✅ AppUsageAssignment EXISTS: ' + assignments[0].Id);
            System.debug('   AppUsageType: ' + assignments[0].AppUsageType);
        } else {
            System.debug('❌ No AppUsageAssignment found');
        }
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
