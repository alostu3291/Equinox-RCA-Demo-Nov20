# Order Activation Guide

## ✅ AUTOMATED ACTIVATION IS NOW LIVE!

A **Record-Triggered Flow** has been deployed that automatically activates Orders after a 2-minute delay. No manual configuration needed!

**Flow Name:** `Activate_Order_After_Tax_Calculation`
**Status:** Active and deployed ✅

---

## How It Works

When a user completes checkout:

1. ✅ **Account/Contact created**
2. ✅ **Order created** (Status = Draft)
3. ✅ **Products added** (OrderItems with quantity = 1)
4. ✅ **AppUsageAssignment created** (AppUsageType = 'RevenueLifecycleManagement')
5. ✅ **Flow triggers** (scheduled path: 2 minutes)
6. ✅ **Order activated** (Status = Activated)
7. ✅ **Assets/Billing Schedules created** (RLM assetization)

---

## Why the 2-Minute Delay?

RLM (Revenue Lifecycle Management) Orders require **tax calculation** before they can be activated. The error you'd see if activating too early:

```
FAILED_ACTIVATION: You can't activate Revenue Lifecycle Management Orders
with a pending Tax Calculation
```

The Flow waits 2 minutes to allow tax calculation to complete, then activates the Order automatically.

---

## Testing the Automation

### Test the Complete Flow:

```bash
sf apex run -f scripts/TestFlowActivation.apex -o Equinox
```

This creates an Order via checkout and shows the Flow scheduled to activate it.

### Verify Activation (run 2+ minutes later):

```bash
sf apex run -f scripts/VerifyActivation.apex -o Equinox
```

This verifies:
- Order Status = Activated ✅
- Assets created ✅
- Billing Schedules created ✅

---

## Alternative Activation Options

If you need to modify the automation behavior, here are other options:

### Option 1: Manual Activation (Testing/Override)

**Best for**: Testing individual orders, troubleshooting

**Steps:**
1. Navigate to the Order record
2. Click **Activate** button (or change Status to "Activated")
3. RLM assetization runs automatically
4. Assets and Billing Schedules created

**Note:** The Flow will still try to activate after 2 minutes, but if already activated, it has no effect.

---

### Option 2: Modify the Existing Flow

**Current Flow:** `Activate_Order_After_Tax_Calculation` (already deployed ✅)

**To modify:**
1. Setup → Flows → Find "Activate Order After Tax Calculation"
2. Edit the scheduled path timing (currently 2 minutes)
3. Add additional criteria if needed
4. Save and activate

**File location:** `force-app/main/default/flows/Activate_Order_After_Tax_Calculation.flow-meta.xml`

---

### Option 3: Apex Trigger (Advanced)

**Best for**: Custom business logic

```apex
trigger OrderActivationTrigger on Order (after update) {
    List<Order> ordersToActivate = new List<Order>();
    
    for (Order ord : Trigger.new) {
        if (ord.Status == 'Draft' && ord.Type == 'New') {
            // Check if has OrderItems
            Integer itemCount = [SELECT COUNT() FROM OrderItem WHERE OrderId = :ord.Id];
            if (itemCount > 0) {
                ordersToActivate.add(new Order(
                    Id = ord.Id,
                    Status = 'Activated'
                ));
            }
        }
    }
    
    if (!ordersToActivate.isEmpty()) {
        update ordersToActivate;
    }
}
```

**Pros:**
- Full control
- Can handle complex scenarios

**Cons:**
- Requires development
- Must handle governor limits

---

## Testing Activation

### Test Script 1: Check Order Status

```apex
// Get most recent order
Order ord = [SELECT Id, Status FROM Order ORDER BY CreatedDate DESC LIMIT 1];
System.debug('Order Status: ' + ord.Status);

// Check OrderItems
Integer itemCount = [SELECT COUNT() FROM OrderItem WHERE OrderId = :ord.Id];
System.debug('OrderItems: ' + itemCount);

// Check AppUsageAssignment
Integer auaCount = [
    SELECT COUNT() 
    FROM AppUsageAssignment 
    WHERE RecordId = :ord.Id 
    AND AppUsageType = 'RevenueLifecycleManagement'
];
System.debug('AppUsageAssignment: ' + (auaCount > 0 ? 'YES' : 'NO'));

if (ord.Status == 'Draft' && itemCount > 0 && auaCount > 0) {
    System.debug('✅ Order is READY to be activated');
}
```

### Test Script 2: Verify Assetization After Activation

```apex
// Get activated order
Order ord = [
    SELECT Id, AccountId, Status 
    FROM Order 
    WHERE Status = 'Activated' 
    ORDER BY CreatedDate DESC 
    LIMIT 1
];

// Check Assets
List<Asset> assets = [
    SELECT Id, Name, Product2.Name, Status, Quantity
    FROM Asset
    WHERE AccountId = :ord.AccountId
    AND CreatedDate = TODAY
];

System.debug('Assets Created: ' + assets.size());
for (Asset a : assets) {
    System.debug('  - ' + a.Product2.Name + ' (Status: ' + a.Status + ')');
}
```

---

## What Happens After Activation

When an Order is activated, the RLM Submit Order Flow runs:

1. ✅ **Checks for AppUsageAssignment** (must have AppUsageType = 'RevenueLifecycleManagement')
2. ✅ **Creates Assets** (one per OrderItem with recurring products)
3. ✅ **Creates Subscriptions** (if using Subscription Management)
4. ✅ **Creates Billing Schedules** (for recurring revenue)
5. ✅ **Updates Asset status** to Active

---

## Troubleshooting

### Error: "You can't activate Revenue Lifecycle Management Orders with a pending Tax Calculation"

**Solution:** Wait 1-2 minutes after Order creation, then activate. Or use Option 2/3 with scheduled activation.

### Error: "The order must have a related Application Usage Assignment"

**Solution:** This should not happen with the new code - AppUsageAssignment is created automatically. Verify it exists:

```apex
List<AppUsageAssignment> aua = [
    SELECT Id, AppUsageType 
    FROM AppUsageAssignment 
    WHERE RecordId = :orderId
];
```

### No Assets Created After Activation

**Check:**
1. Order Status = 'Activated' ✅
2. AppUsageAssignment exists ✅
3. OrderItems have ServiceDate (for recurring products) ✅
4. OrderItems have BillingFrequency2 and PeriodBoundary ✅
5. Products have ProductSellingModel (Evergreen) ✅

---

## Recommended Setup for Production

**Use Option 2 (Process Builder) with these settings:**

1. **Process Name:** "Auto-Activate Membership Orders"
2. **Trigger:** Order update
3. **Criteria:** Status = Draft, Type = New
4. **Scheduled Action:** 2 minutes after update
5. **Action:** Set Status = Activated

This gives time for:
- Tax calculation to complete
- Any validation rules to run
- System processes to finish

---

## Summary

✅ **Orders are created with all required data**
✅ **AppUsageAssignment is added automatically**
✅ **Products have correct subscription fields**
✅ **Flow automatically activates Orders after 2 minutes**
✅ **After activation, RLM creates Assets/Subscriptions**

**Current State:** The complete automation is deployed and active! Orders from checkout will automatically activate and create Assets/Billing Schedules.
