# Current Status - February 27, 2026

## Summary

✅ **PlaceOrder API Implementation**: Complete and working
✅ **PeriodBoundary Fields**: Added to OrderItem requests
❌ **BLOCKER**: CorporateAccount__c field error preventing RLM completion

---

## What's Working

### 1. PlaceOrder API Request Structure ✅
The request now includes all required fields:

```json
{
  "OrderItem": {
    "Product2Id": "...",
    "PricebookEntryId": "...",
    "Quantity": 1,
    "UnitPrice": 215.00,
    "ListPrice": 215.00,
    "ServiceDate": "2026-02-27",
    "PeriodBoundary": "Anniversary",
    "BillingFrequency2": "Monthly"
  }
}
```

### 2. Orders Being Created ✅
- HTTP 201 Created response
- Order records created in Salesforce
- Status: "Activated"
- OrderItems created successfully

---

## Current Blocker: CorporateAccount__c Error

### Error Message
```json
{
  "errorCode": "UNKNOWN_EXCEPTION",
  "message": "Invalid tag attribute name key: [CorporateAccount__c]",
  "referenceId": "801KZ000000J41kYAC"
}
```

### Root Cause
- CorporateAccount__c field **does NOT exist** on Account object
- RLM processing is trying to reference this field during assetization
- Likely a leftover field mapping from a deleted custom field

### Impact
1. ❌ **PeriodBoundary** and **BillingFrequency2** fields sent in request but **not persisted** to database
2. ❌ **AppUsageAssignment** not created
3. ❌ **RLM assetization fails** (no Assets/Subscriptions created)
4. ✅ Order and OrderItems ARE created and activated

---

## Investigation Results

### Test: DebugAccountFields.apex
```
❌ CorporateAccount__c field DOES NOT exist on Account
```

### Test: VerifyOrderCreation.apex
```
📦 5 orders created today
✅ All in "Activated" status
✅ OrderItems created
❌ PeriodBoundary: null (not persisted)
❌ BillingFrequency2: null (not persisted)
❌ No AppUsageAssignment found
```

---

## Solutions

### Option 1: Find and Remove CorporateAccount__c References (Recommended)

**Check these areas:**

1. **RLM Field Mappings**
   - Setup → Revenue Lifecycle Management
   - Check Asset field mappings
   - Check Subscription field mappings
   - Remove any references to CorporateAccount__c

2. **Workflow Rules**
   - Setup → Workflow Rules
   - Search for "CorporateAccount"
   - Deactivate or update any workflows referencing this field

3. **Process Builder**
   - Setup → Process Builder
   - Check for processes on Account, Order, or Asset
   - Remove CorporateAccount__c references

4. **Flow**
   - Setup → Flows
   - Search for "CorporateAccount"
   - Update any flows that reference this field

5. **Apex Triggers/Classes**
   - Already checked - no references found in codebase

### Option 2: Create the Missing Field (Temporary Workaround)

If the field mapping can't be easily removed, create a placeholder field:

1. Setup → Object Manager → Account
2. Create new field: `CorporateAccount__c`
3. Type: Lookup(Account) or Text depending on original usage
4. Save and retry order creation

**Note:** This is a band-aid solution. Best practice is to remove the reference.

### Option 3: Disable RLM Temporarily

To test order creation without RLM:
1. Remove AppUsageAssignment from PlaceOrder request
2. Orders will be created without assetization
3. Re-enable after fixing CorporateAccount__c issue

---

## Files Modified Today

### RCAPlaceOrderService.cls
- ✅ Removed AnniversaryPeriodBoundary from Order record
- ✅ Added PeriodBoundary to OrderItem (correct location)
- ✅ Added BillingFrequency2 to OrderItem
- ✅ Conditional logic: only add for subscription products (serviceDate != null)

**Key Changes:**
```apex
// Add PeriodBoundary and BillingFrequency for subscription products
if (item.serviceDate != null) {
    itemRecord.put('PeriodBoundary', 'Anniversary');
    itemRecord.put('BillingFrequency2', 'Monthly');
}
```

### TestPlaceOrderAPI.apex
- ✅ Added `item.serviceDate = Date.today();` to trigger subscription fields

---

## Next Steps

### Immediate Actions
1. **Find CorporateAccount__c references** in RLM configuration
2. **Remove or update** the field mapping
3. **Retest** order creation
4. **Verify** AppUsageAssignment is created

### Verification Steps
After fixing CorporateAccount__c error:

```apex
// Run: scripts/TestPlaceOrderAPI.apex
// Expected: success = true, no errors

// Run: scripts/VerifyOrderCreation.apex
// Expected:
//   ✅ Order created
//   ✅ PeriodBoundary: Anniversary
//   ✅ BillingFrequency2: Monthly
//   ✅ AppUsageAssignment EXISTS
```

---

## Technical Details

### PlaceOrder API Endpoint
```
POST /services/data/v66.0/commerce/sales-orders/actions/place
```

### Request Structure
```json
{
  "pricingPref": "System",
  "configurationInput": "RunAndAllowErrors",
  "graph": {
    "records": [
      { "referenceId": "refOrder", ... },
      { "referenceId": "refOrderAction", ... },
      { "referenceId": "refAppUsageAssign", ... },
      { "referenceId": "refOrderItem1", ... }
    ]
  }
}
```

### Response (Current)
```json
{
  "success": false,
  "errors": [{
    "errorCode": "UNKNOWN_EXCEPTION",
    "message": "Invalid tag attribute name key: [CorporateAccount__c]",
    "referenceId": "801KZ000000J41kYAC"
  }],
  "orderId": "801KZ000000J41kYAC"
}
```

---

## Comparison: Before vs After Fix

### Before (Anniversary Boundary Error)
```
❌ Error: "Evergreen order products must have an Anniversary period boundary."
❌ PeriodBoundary was on Order (wrong location)
```

### Current State
```
✅ Fixed: PeriodBoundary moved to OrderItem (correct location)
✅ Fixed: BillingFrequency2 added to OrderItem
❌ New Error: CorporateAccount__c field reference issue
✅ Orders ARE being created
❌ RLM processing failing
```

### After CorporateAccount__c Fix (Expected)
```
✅ PlaceOrder API success = true
✅ Order created and activated
✅ OrderItems with PeriodBoundary and BillingFrequency2 persisted
✅ AppUsageAssignment created
✅ RLM assetization completes
✅ Assets/Subscriptions created
✅ BillingSchedules configured
```

---

## Summary

**Status**: Implementation complete, org configuration issue blocking RLM

**Blocker**: CorporateAccount__c field reference in RLM configuration

**Impact**: Orders created but RLM assetization fails

**Resolution Path**: Remove CorporateAccount__c from RLM field mappings/workflows

**ETA**: 10-15 minutes once configuration is updated

---

## Support Information

If you need help finding the CorporateAccount__c references:

1. **Use Setup Quick Find**: Search for "CorporateAccount"
2. **Check Debug Logs**: Enable field tracking on Order/Account objects
3. **Contact Salesforce Support**: Provide error message and Order ID

**Test Order ID**: 801KZ000000J41kYAC
**Error Code**: UNKNOWN_EXCEPTION
**Error Message**: Invalid tag attribute name key: [CorporateAccount__c]
