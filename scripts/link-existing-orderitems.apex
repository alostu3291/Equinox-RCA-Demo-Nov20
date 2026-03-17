/**
 * Link Existing OrderItems to Assets
 *
 * Run this to backfill existing data.
 * The AssetTrigger will handle new Assets going forward.
 */

System.debug('=== Linking Existing OrderItems to Assets ===\n');

// Check current state
Integer totalOrderItems = [SELECT COUNT() FROM OrderItem WHERE Order.Status = 'Activated'];
Integer linkedCount = [SELECT COUNT() FROM OrderItem WHERE Asset__c != null];
Integer unlinkedCount = [
    SELECT COUNT()
    FROM OrderItem
    WHERE Asset__c = null AND Order.Status = 'Activated'
];

System.debug('Total OrderItems (Activated Orders): ' + totalOrderItems);
System.debug('Already Linked: ' + linkedCount);
System.debug('Need Linking: ' + unlinkedCount + '\n');

if (unlinkedCount == 0) {
    System.debug('✅ All OrderItems are already linked to Assets!');
    System.debug('No action needed.');
} else {
    System.debug('Starting batch job to link ' + unlinkedCount + ' OrderItems...\n');

    LinkOrderItemsToAssetsBatch batch = new LinkOrderItemsToAssetsBatch();
    Id batchJobId = Database.executeBatch(batch, 200);

    System.debug('✅ Batch job started successfully!');
    System.debug('Job ID: ' + batchJobId);
    System.debug('\nMonitor progress:');
    System.debug('  Setup → Apex Jobs → ' + batchJobId);
    System.debug('\nThe job will:');
    System.debug('  1. Query all unlinked OrderItems');
    System.debug('  2. Find matching Assets by Account, Product, and Date');
    System.debug('  3. Update OrderItem.Asset__c field');
    System.debug('  4. Display summary when complete');
}
