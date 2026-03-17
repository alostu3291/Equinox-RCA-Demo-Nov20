/**
 * Test PlaceOrder API call to debug the error
 */

System.debug('========================================');
System.debug('Testing PlaceOrder API...');
System.debug('========================================');

try {
    // Get or create Person Account with complete address
    Account testAccount;
    List<Account> personAccounts = [
        SELECT Id, IsPersonAccount, PersonEmail,
               BillingStreet, BillingCity, BillingState, BillingPostalCode, BillingCountry
        FROM Account
        WHERE IsPersonAccount = true
        LIMIT 1
    ];

    if (personAccounts.isEmpty()) {
        // Get Person Account Record Type
        Id personAcctRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('PersonAccount').getRecordTypeId();

        // Create Person Account with complete address
        testAccount = new Account(
            RecordTypeId = personAcctRecordTypeId,
            FirstName = 'Test',
            LastName = 'Member',
            PersonEmail = 'testmember@equinox.test',
            BillingStreet = '123 Madison Avenue',
            BillingCity = 'New York',
            BillingState = 'NY',
            BillingPostalCode = '10016',
            BillingCountry = 'United States'
        );
        insert testAccount;
        System.debug('✓ Created Person Account: ' + testAccount.Id);
    } else {
        testAccount = personAccounts[0];
        System.debug('✓ Using existing Person Account: ' + testAccount.Id);
    }

    System.debug('  Email: ' + testAccount.PersonEmail);
    System.debug('  Address: ' + testAccount.BillingStreet + ', ' + testAccount.BillingCity + ', ' + testAccount.BillingState + ' ' + testAccount.BillingPostalCode);

    // Get test product with V2 code
    Product2 testProduct = [
        SELECT Id, Name, ProductCode
        FROM Product2
        WHERE ProductCode = 'EQ_SELECT_V2'
        LIMIT 1
    ];
    System.debug('Product: ' + testProduct.Name + ' (' + testProduct.Id + ')');

    // Get pricebook entry
    Id stdPricebookId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
    PricebookEntry pbe = [
        SELECT Id, UnitPrice, ProductSellingModelId
        FROM PricebookEntry
        WHERE Product2Id = :testProduct.Id
        AND Pricebook2Id = :stdPricebookId
        LIMIT 1
    ];
    System.debug('PricebookEntry: ' + pbe.Id + ' ($' + pbe.UnitPrice + ')');

    // Build order item request
    RCAPlaceOrderService.OrderItemRequest item = new RCAPlaceOrderService.OrderItemRequest();
    item.productId = testProduct.Id;
    item.pricebookEntryId = pbe.Id;
    item.quantity = 1;
    item.unitPrice = pbe.UnitPrice;
    item.listPrice = pbe.UnitPrice;
    item.serviceDate = Date.today();  // CRITICAL for subscription products!

    System.debug('');
    System.debug('Calling PlaceOrder API...');

    // Call PlaceOrder API
    RCAPlaceOrderService.PlaceOrderResult result = RCAPlaceOrderService.placeOrderSync(
        testAccount.Id,
        null,
        stdPricebookId,
        new List<RCAPlaceOrderService.OrderItemRequest>{ item },
        Date.today()
    );

    System.debug('');
    System.debug('========================================');
    if (result.success) {
        System.debug('✅ SUCCESS!');
        System.debug('Order ID: ' + result.orderId);
        System.debug('Status Code: ' + result.statusCode);
    } else {
        System.debug('❌ FAILED');
        System.debug('Status Code: ' + result.statusCode);
        System.debug('Error: ' + result.errorMessage);
    }
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('========================================');
    System.debug('❌ EXCEPTION CAUGHT');
    System.debug('Error: ' + e.getMessage());
    System.debug('Type: ' + e.getTypeName());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack: ' + e.getStackTraceString());
    System.debug('========================================');
}
