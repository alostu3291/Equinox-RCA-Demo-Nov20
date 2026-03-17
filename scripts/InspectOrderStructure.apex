/**
 * Inspect the order structure to see billing frequency and date fields
 */

System.debug('========================================');
System.debug('Inspecting Order Structure...');
System.debug('========================================');

try {
    // Query the example order
    Order exampleOrder = [
        SELECT Id, OrderNumber, Status, EffectiveDate, Type,
               (SELECT Id, Product2.Name, Product2.ProductCode,
                       Quantity, UnitPrice, ListPrice,
                       ServiceDate, EndDate,
                       BillingFrequency2,
                       PeriodBoundary, PeriodBoundaryStartMonth, PeriodBoundaryDay,
                       OrderItemNumber
                FROM OrderItems)
        FROM Order
        WHERE Id = '801KZ000000IxY8YAK'
        LIMIT 1
    ];

    System.debug('\n📋 ORDER DETAILS:');
    System.debug('Order Number: ' + exampleOrder.OrderNumber);
    System.debug('Status: ' + exampleOrder.Status);
    System.debug('EffectiveDate: ' + exampleOrder.EffectiveDate);
    System.debug('Type: ' + exampleOrder.Type);

    System.debug('\n📦 ORDER ITEMS (' + exampleOrder.OrderItems.size() + '):');
    for (OrderItem item : exampleOrder.OrderItems) {
        System.debug('\n--- Item #' + item.OrderItemNumber + ' ---');
        System.debug('Product: ' + item.Product2.Name);
        System.debug('Product Code: ' + item.Product2.ProductCode);
        System.debug('Quantity: ' + item.Quantity);
        System.debug('UnitPrice: $' + item.UnitPrice);
        System.debug('ServiceDate: ' + item.ServiceDate);
        System.debug('EndDate: ' + item.EndDate);
        System.debug('BillingFrequency2: ' + item.BillingFrequency2);
        System.debug('PeriodBoundary: ' + item.PeriodBoundary);
        System.debug('PeriodBoundaryStartMonth: ' + item.PeriodBoundaryStartMonth);
        System.debug('PeriodBoundaryDay: ' + item.PeriodBoundaryDay);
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
