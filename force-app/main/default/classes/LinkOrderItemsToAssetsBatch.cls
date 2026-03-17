/**
 * Batch job to link existing OrderItems to Assets
 * Run this once to backfill existing data
 *
 * Usage:
 *   LinkOrderItemsToAssetsBatch batch = new LinkOrderItemsToAssetsBatch();
 *   Database.executeBatch(batch, 200);
 */
public class LinkOrderItemsToAssetsBatch implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query OrderItems that don't have Asset linked
        return Database.getQueryLocator([
            SELECT Id, Product2Id, ServiceDate, Order.AccountId, Asset__c
            FROM OrderItem
            WHERE Asset__c = null
            AND Order.Status = 'Activated'
        ]);
    }

    public void execute(Database.BatchableContext bc, List<OrderItem> orderItems) {
        // Build map of matching criteria
        Map<String, OrderItem> orderItemMap = new Map<String, OrderItem>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> productIds = new Set<Id>();

        for (OrderItem oi : orderItems) {
            accountIds.add(oi.Order.AccountId);
            productIds.add(oi.Product2Id);

            String key = String.valueOf(oi.Order.AccountId) + '_' +
                         String.valueOf(oi.Product2Id) + '_' +
                         String.valueOf(oi.ServiceDate);
            orderItemMap.put(key, oi);
        }

        // Query matching Assets
        List<Asset> matchingAssets = [
            SELECT Id, AccountId, Product2Id, InstallDate, PurchaseDate
            FROM Asset
            WHERE AccountId IN :accountIds
            AND Product2Id IN :productIds
            AND Status IN ('Purchased', 'Active', 'Shipped', 'Installed')
        ];

        // Match Assets to OrderItems
        Integer matchCount = 0;
        for (Asset asset : matchingAssets) {
            Date assetDate = asset.InstallDate != null ? asset.InstallDate : asset.PurchaseDate;
            String key = String.valueOf(asset.AccountId) + '_' +
                         String.valueOf(asset.Product2Id) + '_' +
                         String.valueOf(assetDate);

            if (orderItemMap.containsKey(key)) {
                orderItemMap.get(key).Asset__c = asset.Id;
                matchCount++;
            }
        }

        // Update OrderItems
        List<OrderItem> toUpdate = new List<OrderItem>();
        for (OrderItem oi : orderItemMap.values()) {
            if (oi.Asset__c != null) {
                toUpdate.add(oi);
            }
        }

        if (!toUpdate.isEmpty()) {
            try {
                update toUpdate;
                System.debug('Batch: Linked ' + toUpdate.size() + ' OrderItems to Assets');
            } catch (Exception e) {
                System.debug('Batch: Error updating OrderItems: ' + e.getMessage());
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('===== Batch Job Complete =====');

        // Query stats
        Integer linked = [SELECT COUNT() FROM OrderItem WHERE Asset__c != null];
        Integer unlinked = [
            SELECT COUNT()
            FROM OrderItem
            WHERE Asset__c = null
            AND Order.Status = 'Activated'
        ];

        System.debug('Total OrderItems linked to Assets: ' + linked);
        System.debug('Total OrderItems still unlinked: ' + unlinked);

        if (unlinked > 0) {
            System.debug('⚠️ Some OrderItems could not be matched to Assets.');
            System.debug('This may be normal if Assets haven\'t been created yet.');
        } else {
            System.debug('✅ All OrderItems successfully linked!');
        }
    }
}
