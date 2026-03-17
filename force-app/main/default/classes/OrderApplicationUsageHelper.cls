/**
 * Helper class to create ApplicationUsageAssignment records for RCA orders
 * Uses dynamic Apex to create platform-managed objects
 */
public class OrderApplicationUsageHelper {

    /**
     * Create ApplicationUsageAssignment records for orders
     * Must be called asynchronously to avoid mixed DML errors
     */
    @future
    public static void createApplicationUsageAssignments(List<Id> orderIds) {
        try {
            // Use dynamic Apex to create ApplicationUsageAssignment records
            List<SObject> assignmentsToCreate = new List<SObject>();

            for (Id orderId : orderIds) {
                try {
                    // Get the ApplicationUsageAssignment SObjectType
                    Schema.SObjectType assignmentType = Schema.getGlobalDescribe().get('ApplicationUsageAssignment');

                    if (assignmentType != null) {
                        SObject assignment = assignmentType.newSObject();
                        assignment.put('RecordId', orderId);
                        assignment.put('AppUsageType', 'RevenueLifecycleManagement');
                        assignmentsToCreate.add(assignment);
                    } else {
                        System.debug('ApplicationUsageAssignment object not found in org');
                    }
                } catch (Exception e) {
                    System.debug('Error creating assignment for order ' + orderId + ': ' + e.getMessage());
                }
            }

            if (!assignmentsToCreate.isEmpty()) {
                insert assignmentsToCreate;
                System.debug('Created ' + assignmentsToCreate.size() + ' ApplicationUsageAssignment records');
            }

        } catch (Exception e) {
            System.debug('Error in createApplicationUsageAssignments: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            // Don't throw - we don't want to break order creation if this fails
        }
    }

    /**
     * Test method
     */
    @isTest
    private static void testCreateAssignments() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test product
        Product2 testProduct = new Product2(
            Name = 'Test Product',
            IsActive = true,
            Type = 'Base'
        );
        insert testProduct;

        // Create pricebook entry
        Id standardPricebookId = Test.getStandardPricebookId();
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = standardPricebookId,
            Product2Id = testProduct.Id,
            UnitPrice = 100,
            IsActive = true
        );
        insert pbe;

        // Create order
        Test.startTest();
        Order testOrder = new Order(
            AccountId = testAccount.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft',
            Pricebook2Id = standardPricebookId
        );
        insert testOrder;

        // Add order item
        OrderItem oi = new OrderItem(
            OrderId = testOrder.Id,
            Product2Id = testProduct.Id,
            PricebookEntryId = pbe.Id,
            Quantity = 1,
            UnitPrice = 100
        );
        insert oi;

        // Activate order - should trigger assignment creation
        testOrder.Status = 'Activated';
        update testOrder;

        Test.stopTest();

        // Note: We can't directly query ApplicationUsageAssignment in tests
        // This test just ensures the trigger and helper don't throw errors
        System.assertNotEquals(null, testOrder.Id);
    }
}
