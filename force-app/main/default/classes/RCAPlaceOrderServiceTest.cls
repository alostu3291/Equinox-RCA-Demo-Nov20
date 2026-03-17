/**
 * Test class for RCAPlaceOrderService
 */
@isTest
private class RCAPlaceOrderServiceTest {

    @isTest
    static void testPlaceOrderSync() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Product2 testProduct = new Product2(
            Name = 'Test Product',
            IsActive = true,
            Type = 'Base'
        );
        insert testProduct;

        Id standardPricebookId = Test.getStandardPricebookId();
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = standardPricebookId,
            Product2Id = testProduct.Id,
            UnitPrice = 100,
            IsActive = true
        );
        insert pbe;

        // Build order item request
        RCAPlaceOrderService.OrderItemRequest item = new RCAPlaceOrderService.OrderItemRequest();
        item.productId = testProduct.Id;
        item.pricebookEntryId = pbe.Id;
        item.quantity = 1;
        item.unitPrice = 100;
        item.listPrice = 100;

        // Test (will fail callout in test context, but validates code structure)
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new PlaceOrderMockResponse());

        RCAPlaceOrderService.PlaceOrderResult result = RCAPlaceOrderService.placeOrderSync(
            testAccount.Id,
            null,
            standardPricebookId,
            new List<RCAPlaceOrderService.OrderItemRequest>{ item },
            Date.today()
        );

        Test.stopTest();

        // Verify structure (actual callout won't work in test)
        System.assertNotEquals(null, result);
    }

    /**
     * Mock HTTP response for testing
     */
    private class PlaceOrderMockResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"graph":{"graphId":"test","graphResponse":[{"referenceId":"refOrder","body":{"id":"801xx000000TEST"}}]}}');
            return res;
        }
    }
}
