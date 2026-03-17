/**
 * Test order creation directly without AuraHandledException
 */

System.debug('========================================');
System.debug('Testing Direct Order Creation');
System.debug('========================================');

// Get or create test account
Account testAccount;
List<Account> accounts = [
    SELECT Id, IsPersonAccount, PersonEmail, PersonContactId
    FROM Account
    WHERE IsPersonAccount = true
    LIMIT 1
];

if (accounts.isEmpty()) {
    // Create Person Account
    Id personAcctRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND IsPersonType = true LIMIT 1].Id;

    testAccount = new Account(
        RecordTypeId = personAcctRecordTypeId,
        FirstName = 'Test',
        LastName = 'OrderMember',
        PersonEmail = 'testorder' + System.currentTimeMillis() + '@equinox.test',
        BillingStreet = '123 Madison Avenue',
        BillingCity = 'New York',
        BillingState = 'NY',
        BillingPostalCode = '10016',
        BillingCountry = 'United States'
    );

    // Set Corporate Account field
    testAccount.put('Corporate_Account__c', '001KZ00000GPqwNYAT');
    insert testAccount;

    // Re-query to get PersonContactId
    testAccount = [
        SELECT Id, IsPersonAccount, PersonEmail, PersonContactId
        FROM Account
        WHERE Id = :testAccount.Id
    ];

    System.debug('✓ Created Person Account: ' + testAccount.Id);
} else {
    testAccount = accounts[0];
    System.debug('✓ Using existing account: ' + testAccount.Id);
}

// Get membership product
Product2 membership = [
    SELECT Id, Name, ProductCode
    FROM Product2
    WHERE ProductCode = 'EQ_ALL_ACCESS_V2'
    LIMIT 1
];

System.debug('✓ Product: ' + membership.Name);

// Get pricebook entry
Id stdPricebookId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
PricebookEntry pbe = [
    SELECT Id, UnitPrice
    FROM PricebookEntry
    WHERE Product2Id = :membership.Id
    AND Pricebook2Id = :stdPricebookId
    LIMIT 1
];

System.debug('✓ Pricebook Entry: ' + pbe.Id + ' ($' + pbe.UnitPrice + ')');

// Build order items
List<RCAPlaceOrderService.OrderItemRequest> items = new List<RCAPlaceOrderService.OrderItemRequest>();

RCAPlaceOrderService.OrderItemRequest item = new RCAPlaceOrderService.OrderItemRequest();
item.productId = membership.Id;
item.pricebookEntryId = pbe.Id;
item.quantity = 1;
item.unitPrice = pbe.UnitPrice;
item.listPrice = pbe.UnitPrice;
item.serviceDate = Date.today();
item.endDate = Date.today().addYears(1);
items.add(item);

System.debug('');
System.debug('Calling PlaceOrder API...');

try {
    // Call PlaceOrder API
    RCAPlaceOrderService.PlaceOrderResult result = RCAPlaceOrderService.placeOrderSync(
        testAccount.Id,
        testAccount.PersonContactId,
        stdPricebookId,
        items,
        Date.today()
    );

    System.debug('');
    System.debug('========================================');
    if (result.success) {
        System.debug('✅ SUCCESS!');
        System.debug('Order ID: ' + result.orderId);
        System.debug('Status Code: ' + result.statusCode);

        // Query the order
        Order ord = [
            SELECT Id, OrderNumber, Status, TotalAmount
            FROM Order
            WHERE Id = :result.orderId
        ];
        System.debug('Order Number: ' + ord.OrderNumber);
        System.debug('Status: ' + ord.Status);
        System.debug('Total: $' + ord.TotalAmount);

    } else {
        System.debug('❌ FAILED');
        System.debug('Status Code: ' + result.statusCode);
        System.debug('Error Message: ' + result.errorMessage);
    }
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('========================================');
    System.debug('❌ EXCEPTION');
    System.debug('Message: ' + e.getMessage());
    System.debug('Type: ' + e.getTypeName());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('========================================');
}
