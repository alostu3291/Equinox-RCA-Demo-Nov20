# RCA ApplicationUsageAssignment Issue & Resolution

## Problem

When orders are activated, the `RLM_Submit_Order_on_Activation` flow runs but fails with this error:

```
Error element Assetize_Order (FlowActionCall).
The order must have a related Application Usage Assignment with an Application Usage Type
of RevenueLifecycleManagement or SubscriptionManagement.
```

## Root Cause

The ApplicationUsageAssignment is a platform-managed object that links orders to specific Salesforce applications (like Revenue Lifecycle Management). This assignment determines which application manages the order's lifecycle and assetization.

When orders are created programmatically (via Apex), the ApplicationUsageAssignment is NOT automatically created, unlike orders created through commerce channels.

## Solutions

### Option 1: Use Process Builder Action (Recommended)

Create a Process Builder or Flow that automatically creates the ApplicationUsageAssignment when orders are activated.

**Steps:**
1. Create a Record-Triggered Flow on Order (After Save)
2. Criteria: Status = 'Activated' AND ApplicationUsageAssignment is null
3. Action: Create ApplicationUsageAssignment record
   - RecordId: {!Order.Id}
   - AppUsageType: 'RevenueLifecycleManagement'

### Option 2: Modify RLM Flow

Update the `RLM_Submit_Order_on_Activation` flow to create the ApplicationUsageAssignment before attempting to assetize.

**Current Flow Logic:**
```
1. Get ApplicationUsageAssignment (doesn't exist)
2. Submit Order (succeeds)
3. Assetize Order (fails - no assignment exists)
```

**Fixed Flow Logic:**
```
1. Get ApplicationUsageAssignment
2. If not found, Create ApplicationUsageAssignment
3. Submit Order
4. Assetize Order (now succeeds)
```

### Option 3: Skip Assetization for Programmatic Orders

If you don't need immediate assetization, modify the flow to skip the "Assetize" action when ApplicationUsageAssignment doesn't exist.

**Flow Modification:**
- Add a Decision after "Get ApplicationUsageAssignment"
- Only run "Assetize_Order" if assignment exists
- Otherwise, just submit the order

### Option 4: Use Commerce Cloud Integration

If you have Commerce Cloud or B2B Commerce enabled, create orders through those channels instead of pure Apex. Commerce orders automatically create ApplicationUsageAssignments.

## Immediate Workaround

For now, to prevent the flow from failing:

1. **Deactivate the Assetize action** in the RLM flow temporarily
2. Orders will still create billing schedules and invoices
3. Assetization can happen later via batch process or manually

OR

2. **Create a custom flow** that handles ApplicationUsageAssignment creation:

```apex
// Pseudo-code for custom flow
trigger OrderActivationTrigger on Order (after update) {
    for (Order o : Trigger.new) {
        if (o.Status == 'Activated' && Trigger.oldMap.get(o.Id).Status != 'Activated') {
            // Call flow to create ApplicationUsageAssignment
            Flow.Interview.Create_Application_Usage_Assignment flow =
                new Flow.Interview.Create_Application_Usage_Assignment(
                    new Map<String, Object>{'orderId' => o.Id}
                );
            flow.start();
        }
    }
}
```

## Recommended Action

**Modify the RLM_Submit_Order_on_Activation flow** to create the ApplicationUsageAssignment if it doesn't exist:

1. Open Setup → Flows
2. Find "RLM Submit Order on Activation"
3. Edit the flow
4. After "Get ApplicationUsageAssignment" element:
   - Add Decision: "Assignment Exists?"
   - If No → Add Create Records element
     - Object: ApplicationUsageAssignment
     - Fields:
       - RecordId = {!$Record.Id}
       - AppUsageType = RevenueLifecycleManagement
5. Save and Activate

This ensures all orders (programmatic or otherwise) have the required assignment before assetization.

## Impact of Not Fixing

Without ApplicationUsageAssignment:
- ✅ Orders still activate
- ✅ Billing schedules still created
- ✅ Invoices still generated
- ❌ Assets/Subscriptions NOT created automatically
- ❌ Subscription management features unavailable
- ❌ Auto-renewal might not work properly

## Testing After Fix

1. Create a test order through your Equinox experience
2. Order should activate successfully
3. Check that ApplicationUsageAssignment was created:
   ```apex
   // Query to verify
   SELECT Id, RecordId, AppUsageType
   FROM ApplicationUsageAssignment
   WHERE RecordId = '<ORDER_ID>'
   ```
4. Verify Assets were created:
   ```sql
   SELECT Id, Product2.Name, Status, LifecycleStartDate
   FROM Asset
   WHERE PurchaseDate >= TODAY
   ```

## Status

**Current**: Flow fails at Assetize_Order step
**Required**: Modify flow to create ApplicationUsageAssignment
**Priority**: High (prevents subscription asset creation)
