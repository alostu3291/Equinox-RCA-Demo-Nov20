# Freeze Request Enhancement: Term Subscription Support

## Overview

Enhanced the freeze management system to properly handle **Term Monthly** and **Term Annual** subscriptions by setting the `EndDate` field on QuoteLineItems during amendment quote creation.

## Problem

Previous implementation only handled **Evergreen** subscriptions:
- Set `BillingFrequency` and `PeriodBoundary` fields
- Did NOT set `EndDate` field
- Hardcoded to 'Monthly' frequency

For **Term subscriptions**, the `EndDate` field is **required** on QuoteLineItems to maintain the original subscription end date through the freeze period.

## Solution

### Changes to `FreezeAmendmentQuoteService.cls`

#### 1. Query Asset LifecycleEndDate (line 172)
Added `LifecycleStartDate` and `LifecycleEndDate` to Asset query:

```apex
SELECT Id, Name, AccountId, Product2Id, Quantity, Status,
       LifecycleStartDate, LifecycleEndDate,  // <- ADDED
       Product2.Name,
       ...
```

#### 2. Enhanced `createFreezeQuoteLineItem()` (lines 328-410)

**Added ProductSellingModel Detection:**
```apex
// Query PricebookEntry to get ProductSellingModel
PricebookEntry pbe = [
    SELECT Id, ProductSellingModelId, ProductSellingModel.Name,
           ProductSellingModel.PricingTermUnit
    FROM PricebookEntry
    WHERE Id = :pricebookEntryId
    LIMIT 1
];
```

**Added Conditional Logic for Term vs Evergreen:**

**Term Monthly:**
```apex
if (psmName == 'Term Monthly' || (psmName.contains('Term') && pricingTermUnit == 'Months')) {
    lineItem.BillingFrequency = 'Monthly';
    lineItem.PeriodBoundary = 'Anniversary';
    if (asset.LifecycleEndDate != null) {
        lineItem.EndDate = asset.LifecycleEndDate.date(); // <- KEY CHANGE
    }
}
```

**Term Annual:**
```apex
if (psmName == 'Term Annual' || (psmName.contains('Term') && pricingTermUnit == 'Annual')) {
    lineItem.BillingFrequency = 'Annual';
    lineItem.PeriodBoundary = 'Anniversary';
    if (asset.LifecycleEndDate != null) {
        lineItem.EndDate = asset.LifecycleEndDate.date(); // <- KEY CHANGE
    }
}
```

**Evergreen (unchanged behavior):**
```apex
if (psmName == 'Evergreen Monthly' || pricingTermUnit == 'Month') {
    lineItem.BillingFrequency = 'Monthly';
    lineItem.PeriodBoundary = 'Anniversary';
    // NO EndDate for evergreen
}
```

**One-Time (unchanged behavior):**
```apex
if (psmName == 'One-Time') {
    // No billing frequency or EndDate
}
```

#### 3. Enhanced `createRestoreQuoteLineItem()` (lines 412-490)

Applied the **same logic** to the freeze-end QuoteLineItem:
- Detects ProductSellingModel
- Sets EndDate for Term Monthly/Annual
- Does NOT set EndDate for Evergreen
- Handles One-Time products

## Field Mapping Summary

| ProductSellingModel | BillingFrequency | PeriodBoundary | EndDate | Notes |
|---------------------|------------------|----------------|---------|-------|
| Term Monthly | 'Monthly' | 'Anniversary' | Asset.LifecycleEndDate | ✅ NEW |
| Term Annual | 'Annual' | 'Anniversary' | Asset.LifecycleEndDate | ✅ NEW |
| Evergreen Monthly | 'Monthly' | 'Anniversary' | (null) | No change |
| Evergreen Annual | 'Annual' | 'Anniversary' | (null) | No change |
| One-Time | (null) | (null) | (null) | No change |

## Example: Joan Arcadia's Term Monthly Subscription

**Asset:**
- Product: Term Monthly Subscription
- LifecycleStartDate: 2026-01-01
- LifecycleEndDate: 2026-12-31

**Freeze Request:**
- Start: 2026-03-21
- End: 2026-04-04 (14 days)

**Result - QuoteLineItem #1 (Freeze Start):**
```apex
QuoteLineItem:
  Quantity: -1              // Decrement to zero
  ServiceDate: 2026-03-21   // Freeze start
  StartDate: 2026-03-21     // Freeze start
  EndDate: 2026-12-31       // <- Asset's original end date
  BillingFrequency: 'Monthly'
  PeriodBoundary: 'Anniversary'
```

**Result - QuoteLineItem #2 (Freeze End):**
```apex
QuoteLineItem:
  Quantity: +1              // Restore to one
  ServiceDate: 2026-04-04   // Freeze end
  StartDate: 2026-04-04     // Freeze end
  EndDate: 2026-12-31       // <- Asset's original end date
  BillingFrequency: 'Monthly'
  PeriodBoundary: 'Anniversary'
```

## Testing

### Test Script
Run: `sf apex run -f scripts/TestFreezeTermSubscription_JoanArcadia.apex`

**Expected Results:**
1. ✅ Freeze request created for Joan Arcadia's Term Monthly asset
2. ✅ Amendment quote created with 2 QuoteLineItems
3. ✅ Both QuoteLineItems have `EndDate = 2026-12-31`
4. ✅ BillingFrequency = 'Monthly'
5. ✅ PeriodBoundary = 'Anniversary'

### Validation Checks
```apex
// Verify EndDate is set
QuoteLineItem qli = [SELECT EndDate FROM QuoteLineItem WHERE Id = :qliId];
System.assertEquals(asset.LifecycleEndDate.date(), qli.EndDate);

// Verify billing fields
System.assertEquals('Monthly', qli.BillingFrequency);
System.assertEquals('Anniversary', qli.PeriodBoundary);
```

## Why This Matters

**Without EndDate on Term Subscriptions:**
- Quote-to-Order conversion may fail
- AssetStatePeriod may not maintain correct term dates
- Subscription may extend beyond original end date
- Billing may continue past intended term

**With EndDate on Term Subscriptions:**
- ✅ Maintains original subscription term through freeze
- ✅ Billing resumes correctly after freeze with proper end date
- ✅ AssetStatePeriod reflects correct term boundaries
- ✅ RCA properly handles term-based subscription logic

## Design Decisions

### 1. Only Set EndDate for Term Subscriptions
**Rationale:** Evergreen subscriptions have no end date by definition. Setting EndDate on Evergreen would incorrectly convert them to term-based.

### 2. Use Asset.LifecycleEndDate
**Rationale:** This is the source of truth for when the subscription term ends. Must be preserved through freeze period.

### 3. Null Check on LifecycleEndDate
**Rationale:** If null, it's either One-Time or Evergreen PSM (not Term). Skip EndDate setting.

### 4. Detect PSM via PricebookEntry
**Rationale:** ProductSellingModel is linked to PricebookEntry, not Product2 directly. This gives us accurate PSM info.

## Files Modified

```
force-app/main/default/classes/
  └── FreezeAmendmentQuoteService.cls
      - queryAssetForAmendment(): Added LifecycleEndDate field
      - createFreezeQuoteLineItem(): Added PSM detection + EndDate logic
      - createRestoreQuoteLineItem(): Added PSM detection + EndDate logic

scripts/
  └── TestFreezeTermSubscription_JoanArcadia.apex (NEW)
      - End-to-end test for Term Monthly freeze
      - Validates EndDate is set correctly

docs/
  └── FREEZE-TERM-SUBSCRIPTION-ENHANCEMENT.md (THIS FILE)
```

## Next Steps

1. ✅ Deploy changes to sandbox
2. ⏳ Test with Joan Arcadia's Term Monthly subscription
3. ⏳ Convert Quote to Order
4. ⏳ Verify AssetStatePeriod has correct EndDate
5. ⏳ Test billing during freeze (should be $0)
6. ⏳ Test billing after freeze (should resume)
7. ⏳ Test with Term Annual subscription
8. ⏳ Test with Evergreen (ensure EndDate NOT set)

## Related Documentation

- `FREEZE-QUOTE-AMENDMENT-GUIDE.md` - Original freeze implementation
- `FREEZE-MANAGEMENT-DESIGN.md` - Overall freeze system design
- `DEPLOYMENT-COMPLETE.md` - PlaceTransaction implementation

## Git Branch

Feature branch: `feature/freeze-term-subscriptions`

```bash
# View changes
git diff main

# Commit changes
git add force-app/main/default/classes/FreezeAmendmentQuoteService.cls
git add scripts/TestFreezeTermSubscription_JoanArcadia.apex
git add docs/FREEZE-TERM-SUBSCRIPTION-ENHANCEMENT.md
git commit -m "Add Term subscription support to freeze amendments"
```
