# OrderItem to Asset Linking - Implementation Guide

## Overview

The freeze management system requires a link between `OrderItem` and `Asset` to identify which subscription to freeze. Since your org doesn't have the standard RCA `AssetId` field on OrderItem, we created a custom lookup field: `OrderItem.Asset__c`.

This document explains how to populate this field.

---

## Why This is Needed

When a freeze request is submitted:
1. System looks up the `Asset` (membership)
2. Queries the related `OrderItem` via `Asset__c` lookup
3. Creates an amendment on the OrderItem to set quantity to 0
4. RCB stops billing automatically

Without this link, the freeze system cannot modify billing.

---

## Population Strategies

### Option 1: Via Your Existing PlaceTransaction Flow ✅ **RECOMMENDED**

Since you already have a PlaceTransaction flow for adding products to orders, extend it to create the Asset link.

**Your Current Flow:**
```
Account (DML) → Order (DML) → Flow → FlowAction → PlaceTransaction API
```

**Updated Flow:**
```
Account (DML) → Order (DML) → Flow → FlowAction → PlaceTransaction API
                                                    ↓
                                                Query created OrderItems
                                                    ↓
                                                Create Assets (if not auto-created)
                                                    ↓
                                                Link OrderItem.Asset__c
```

#### Implementation:

**Step 1: After PlaceTransaction, query the OrderItems**

```apex
// In your RCAPlaceTransactionFlowAction.cls
public class FlowResult {
    @InvocableVariable
    public String orderId;

    @InvocableVariable
    public Boolean success;

    @InvocableVariable
    public String errorMessage;

    @InvocableVariable
    public List<Id> createdOrderItemIds; // ← Add this
}
```

**Step 2: Add method to link OrderItems to Assets**

```apex
/**
 * Link OrderItems to their Assets
 * Call this after PlaceTransaction creates OrderItems
 */
public static void linkOrderItemsToAssets(Id orderId) {
    // Query OrderItems that don't have Asset linked
    List<OrderItem> orderItems = [
        SELECT Id, Product2Id, ServiceDate, Asset__c
        FROM OrderItem
        WHERE OrderId = :orderId
        AND Asset__c = null
    ];

    if (orderItems.isEmpty()) {
        return;
    }

    // Query or create Assets for these OrderItems
    List<Asset> assetsToLink = new List<Asset>();

    for (OrderItem oi : orderItems) {
        // Find existing Asset for this product
        List<Asset> existingAssets = [
            SELECT Id
            FROM Asset
            WHERE Product2Id = :oi.Product2Id
            AND InstallDate = :oi.ServiceDate
            AND Status = 'Purchased'
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        if (!existingAssets.isEmpty()) {
            oi.Asset__c = existingAssets[0].Id;
        } else {
            // Asset doesn't exist yet - will be created by RCA
            // Link will happen in Asset trigger
        }
    }

    update orderItems;
}
```

**Step 3: Call from Flow Action**

```apex
@InvocableMethod(
    label='Add All Products To Order'
    description='Creates OrderItems for all products using PlaceTransaction API'
)
public static List<FlowResult> addAllProductsToOrder(List<FlowInput> inputs) {
    // ... existing PlaceTransaction logic ...

    // After successful transaction:
    if (result.success) {
        // Link OrderItems to Assets
        try {
            linkOrderItemsToAssets(input.orderId);
        } catch (Exception e) {
            System.debug('Warning: Could not link OrderItems to Assets: ' + e.getMessage());
            // Don't fail the flow, just log
        }
    }

    return results;
}
```

---

### Option 2: Asset Trigger (When Assets are Created)

If RCA automatically creates Assets when Orders are activated, link them via trigger.

**Create: AssetTrigger.trigger**

```apex
trigger AssetTrigger on Asset (after insert, after update) {
    if (Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)) {
        AssetTriggerHandler.linkToOrderItems(Trigger.new);
    }
}
```

**Create: AssetTriggerHandler.cls**

```apex
public class AssetTriggerHandler {

    /**
     * Link Assets to their OrderItems
     */
    public static void linkToOrderItems(List<Asset> assets) {
        // Collect Asset IDs and related Order IDs
        Set<Id> assetIds = new Set<Id>();
        Set<Id> productIds = new Set<Id>();
        Set<Date> serviceDates = new Set<Date>();

        for (Asset asset : assets) {
            if (asset.Product2Id != null) {
                assetIds.add(asset.Id);
                productIds.add(asset.Product2Id);
                if (asset.InstallDate != null) {
                    serviceDates.add(asset.InstallDate);
                } else if (asset.PurchaseDate != null) {
                    serviceDates.add(asset.PurchaseDate);
                }
            }
        }

        if (assetIds.isEmpty()) {
            return;
        }

        // Query OrderItems that match these Assets
        List<OrderItem> orderItemsToUpdate = [
            SELECT Id, Product2Id, ServiceDate, Asset__c
            FROM OrderItem
            WHERE Product2Id IN :productIds
            AND ServiceDate IN :serviceDates
            AND Asset__c = null
            AND Order.Status = 'Activated'
        ];

        if (orderItemsToUpdate.isEmpty()) {
            return;
        }

        // Match OrderItems to Assets
        Map<String, Asset> assetMap = new Map<String, Asset>();
        for (Asset asset : assets) {
            String key = String.valueOf(asset.Product2Id) + '_' +
                         String.valueOf(asset.InstallDate != null ? asset.InstallDate : asset.PurchaseDate);
            assetMap.put(key, asset);
        }

        for (OrderItem oi : orderItemsToUpdate) {
            String key = String.valueOf(oi.Product2Id) + '_' + String.valueOf(oi.ServiceDate);
            if (assetMap.containsKey(key)) {
                oi.Asset__c = assetMap.get(key).Id;
            }
        }

        // Update OrderItems with Asset links
        if (!orderItemsToUpdate.isEmpty()) {
            update orderItemsToUpdate;
            System.debug('Linked ' + orderItemsToUpdate.size() + ' OrderItems to Assets');
        }
    }
}
```

---

### Option 3: Scheduled Batch Job (For Existing Data)

If you have existing OrderItems and Assets that need linking, run a batch job.

**Create: LinkOrderItemsToAssetsBatch.cls**

```apex
public class LinkOrderItemsToAssetsBatch implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query OrderItems that don't have Asset linked
        return Database.getQueryLocator([
            SELECT Id, Product2Id, ServiceDate, Order.AccountId
            FROM OrderItem
            WHERE Asset__c = null
            AND Order.Status = 'Activated'
        ]);
    }

    public void execute(Database.BatchableContext bc, List<OrderItem> orderItems) {
        // Build map of matching criteria
        Map<String, OrderItem> orderItemMap = new Map<String, OrderItem>();

        for (OrderItem oi : orderItems) {
            String key = String.valueOf(oi.Order.AccountId) + '_' +
                         String.valueOf(oi.Product2Id) + '_' +
                         String.valueOf(oi.ServiceDate);
            orderItemMap.put(key, oi);
        }

        // Query matching Assets
        Set<Id> accountIds = new Set<Id>();
        Set<Id> productIds = new Set<Id>();

        for (OrderItem oi : orderItems) {
            accountIds.add(oi.Order.AccountId);
            productIds.add(oi.Product2Id);
        }

        List<Asset> matchingAssets = [
            SELECT Id, AccountId, Product2Id, InstallDate, PurchaseDate
            FROM Asset
            WHERE AccountId IN :accountIds
            AND Product2Id IN :productIds
            AND Status IN ('Purchased', 'Active')
        ];

        // Match Assets to OrderItems
        for (Asset asset : matchingAssets) {
            Date assetDate = asset.InstallDate != null ? asset.InstallDate : asset.PurchaseDate;
            String key = String.valueOf(asset.AccountId) + '_' +
                         String.valueOf(asset.Product2Id) + '_' +
                         String.valueOf(assetDate);

            if (orderItemMap.containsKey(key)) {
                orderItemMap.get(key).Asset__c = asset.Id;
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
            update toUpdate;
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Batch job complete');

        // Query stats
        Integer linked = [SELECT COUNT() FROM OrderItem WHERE Asset__c != null];
        Integer unlinked = [SELECT COUNT() FROM OrderItem WHERE Asset__c = null AND Order.Status = 'Activated'];

        System.debug('Linked OrderItems: ' + linked);
        System.debug('Unlinked OrderItems: ' + unlinked);
    }
}
```

**Run the batch:**

```apex
// Execute Anonymous
LinkOrderItemsToAssetsBatch batch = new LinkOrderItemsToAssetsBatch();
Database.executeBatch(batch, 200);
```

---

### Option 4: Flow/Process Builder

Create a Record-Triggered Flow on Order:

**Trigger:** After Save, Status = Activated

**Actions:**
1. Get Records: OrderItems (Order ID = $Record.Id, Asset__c = null)
2. Loop through OrderItems
3. Get Records: Asset (Product2Id = {OrderItem.Product2Id}, InstallDate = {OrderItem.ServiceDate})
4. Update: OrderItem.Asset__c = {Asset.Id}

---

## Verification Scripts

### Check Existing Links

```apex
// How many OrderItems are linked?
Integer linkedCount = [
    SELECT COUNT()
    FROM OrderItem
    WHERE Asset__c != null
];
System.debug('OrderItems linked to Assets: ' + linkedCount);

// How many need linking?
Integer unlinkedCount = [
    SELECT COUNT()
    FROM OrderItem
    WHERE Asset__c = null
    AND Order.Status = 'Activated'
];
System.debug('OrderItems needing Asset link: ' + unlinkedCount);
```

### Test Linking

```apex
// Get a test OrderItem
OrderItem testOI = [
    SELECT Id, Product2Id, ServiceDate, Asset__c, Order.AccountId
    FROM OrderItem
    WHERE Asset__c = null
    AND Order.Status = 'Activated'
    LIMIT 1
];

// Find matching Asset
Asset matchingAsset = [
    SELECT Id
    FROM Asset
    WHERE Product2Id = :testOI.Product2Id
    AND AccountId = :testOI.Order.AccountId
    LIMIT 1
];

// Link them
testOI.Asset__c = matchingAsset.Id;
update testOI;

System.debug('✅ Linked OrderItem ' + testOI.Id + ' to Asset ' + matchingAsset.Id);
```

---

## Best Practices

1. **Link at creation time**: Best to link OrderItems to Assets when they're created (Option 1 or 2)

2. **Prevent duplicates**: Ensure one OrderItem links to one Asset (not multiple)

3. **Handle edge cases**:
   - Multiple Assets for same product? Link to most recent
   - Asset created before OrderItem? Use trigger
   - OrderItem created before Asset? Use Process Builder or Flow

4. **Monitor regularly**: Create report to track unlinked OrderItems

5. **Test thoroughly**: Verify freeze requests work end-to-end after linking

---

## Troubleshooting

### Issue: "No active OrderItem found for this Asset"

**Cause:** OrderItem.Asset__c not populated

**Fix:**
```apex
// Find unlinked OrderItems for an Asset
Asset asset = [SELECT Id, Product2Id, AccountId FROM Asset WHERE Id = 'YOUR_ASSET_ID'];

List<OrderItem> candidates = [
    SELECT Id, Asset__c
    FROM OrderItem
    WHERE Order.AccountId = :asset.AccountId
    AND Product2Id = :asset.Product2Id
    AND Order.Status = 'Activated'
    LIMIT 1
];

if (!candidates.isEmpty()) {
    candidates[0].Asset__c = asset.Id;
    update candidates[0];
    System.debug('✅ Linked OrderItem to Asset');
}
```

### Issue: Multiple OrderItems for one Asset

**Cause:** Amendments create new OrderItems

**Solution:** Link to the most recent active OrderItem:

```apex
OrderItem latestOrderItem = [
    SELECT Id
    FROM OrderItem
    WHERE Asset__c = :assetId
    AND Order.Status = 'Activated'
    ORDER BY CreatedDate DESC
    LIMIT 1
];
```

---

## Summary

**Recommended Implementation:**
1. ✅ Option 1 (PlaceTransaction Flow) for new orders
2. ✅ Option 2 (Asset Trigger) as backup
3. ✅ Option 3 (Batch Job) to backfill existing data

**Timeline:**
- Option 1: 30 mins to implement
- Option 2: 45 mins to implement
- Option 3: 15 mins to run

**Testing:**
```apex
// After implementation, verify freeze works
FreezeRequestService.FreezeRequestResult result =
    FreezeRequestService.submitFreezeRequest(
        assetId,
        Date.today().addDays(1),
        Date.today().addDays(15),
        'Test',
        'Testing OrderItem link'
    );

System.debug('Success: ' + result.success);
System.debug('Decision: ' + result.decision);
// Should succeed without "No active OrderItem found" error
```
