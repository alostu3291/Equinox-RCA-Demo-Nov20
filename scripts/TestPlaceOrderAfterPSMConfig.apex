/**
 * Test PlaceOrder API after configuring Evergreen Monthly PSM
 * Run this after setting Anniversary Period Boundary in Setup
 */

// Get test data
Account acc = [SELECT Id FROM Account WHERE Name LIKE '%Test%' LIMIT 1];
Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE Name = 'Equinox Standard Price Book V2' LIMIT 1];

// Get a membership product (should use Evergreen Monthly PSM)
Product2 membership = [
    SELECT Id, (SELECT Id, UnitPrice FROM PricebookEntries WHERE Pricebook2Id = :pb.Id LIMIT 1)
    FROM Product2
    WHERE ProductCode = 'ALL_ACCESS_MEMBERSHIP_V2'
    LIMIT 1
];

PricebookEntry pbe = membership.PricebookEntries[0];

System.debug('=== Test Data ===');
System.debug('Account: ' + acc.Id);
System.debug('Contact: ' + con.Id);
System.debug('Pricebook: ' + pb.Id);
System.debug('Product: ' + membership.Id);
System.debug('PBE: ' + pbe.Id);

// Build order request
Date today = Date.today();
Date endDate = today.addMonths(1);

List<RCAPlaceOrderService.OrderItemRequest> items = new List<RCAPlaceOrderService.OrderItemRequest>();

RCAPlaceOrderService.OrderItemRequest item = new RCAPlaceOrderService.OrderItemRequest();
item.productId = membership.Id;
item.pricebookEntryId = pbe.Id;
item.quantity = 1;
item.unitPrice = pbe.UnitPrice;
item.listPrice = pbe.UnitPrice;
item.serviceDate = today;
item.endDate = endDate;
items.add(item);

System.debug('\n=== Calling PlaceOrder API ===');

// Call PlaceOrder API
RCAPlaceOrderService.PlaceOrderResult result = RCAPlaceOrderService.placeOrderSync(
    acc.Id,
    con.Id,
    pb.Id,
    items,
    today
);

System.debug('\n=== RESULT ===');
System.debug('Success: ' + result.success);
System.debug('Status Code: ' + result.statusCode);
System.debug('Order ID: ' + result.orderId);
System.debug('Error: ' + result.errorMessage);

if (result.success) {
    System.debug('\n✅ SUCCESS! Order created: ' + result.orderId);

    // Query the created order
    Order ord = [
        SELECT Id, OrderNumber, Status, TotalAmount,
               (SELECT Id, Product2.Name, Quantity, UnitPrice, ServiceDate, PeriodBoundary, BillingFrequency2 FROM OrderItems)
        FROM Order
        WHERE Id = :result.orderId
    ];

    System.debug('\nOrder Details:');
    System.debug('  OrderNumber: ' + ord.OrderNumber);
    System.debug('  Status: ' + ord.Status);
    System.debug('  Total: $' + ord.TotalAmount);

    System.debug('\nOrder Items:');
    for (OrderItem oi : ord.OrderItems) {
        System.debug('  - ' + oi.Product2.Name);
        System.debug('    Quantity: ' + oi.Quantity);
        System.debug('    Price: $' + oi.UnitPrice);
        System.debug('    ServiceDate: ' + oi.ServiceDate);
        System.debug('    PeriodBoundary: ' + oi.PeriodBoundary);
        System.debug('    BillingFrequency: ' + oi.BillingFrequency2);
    }

    // Check for AppUsageAssignment
    List<AppUsageAssignment> appUsage = [
        SELECT Id, RecordId, AppUsageType
        FROM AppUsageAssignment
        WHERE RecordId = :result.orderId
    ];

    if (!appUsage.isEmpty()) {
        System.debug('\n✅ AppUsageAssignment created: ' + appUsage[0].Id);
    } else {
        System.debug('\n⚠️  WARNING: No AppUsageAssignment found');
    }

} else {
    System.debug('\n❌ FAILED: ' + result.errorMessage);
}
