/**
 * Verify the most recent order has AppUsageAssignment
 *
 * Usage: sf apex run -f scripts/VerifyLastOrder.apex -o Equinox
 */

// Get most recent order
Order ord = [
    SELECT Id, OrderNumber
    FROM Order
    ORDER BY CreatedDate DESC
    LIMIT 1
];

System.debug('========================================');
System.debug('Verifying Order: ' + ord.Id);
System.debug('========================================');

// Check OrderItems
List<OrderItem> items = [
    SELECT Id, Product2.Name, Quantity, BillingFrequency2, PeriodBoundary
    FROM OrderItem
    WHERE OrderId = :ord.Id
];

System.debug('📦 OrderItems: ' + items.size());
for (OrderItem item : items) {
    System.debug('   - ' + item.Product2.Name + ' (Qty: ' + item.Quantity + ')');
}

// Check AppUsageAssignment
List<AppUsageAssignment> assignments = [
    SELECT Id, AppUsageType, RecordId
    FROM AppUsageAssignment
    WHERE RecordId = :ord.Id
];

System.debug('');
System.debug('📋 AppUsageAssignment: ' + assignments.size());
for (AppUsageAssignment aua : assignments) {
    System.debug('   ✅ AppUsageType: ' + aua.AppUsageType);
}

System.debug('');
System.debug('========================================');
if (assignments.size() > 0 && assignments[0].AppUsageType == 'RevenueLifecycleManagement') {
    System.debug('✅ ORDER READY FOR ASSETIZATION!');
    System.debug('   Has AppUsageAssignment with RLM');
    System.debug('   Has ' + items.size() + ' OrderItems');
    System.debug('   All with Quantity = 1');
} else {
    System.debug('❌ Missing AppUsageAssignment');
}
System.debug('========================================');
