# Equinox Freeze Management - Final Architecture

## ✅ Complete System Overview

The freeze management system is now fully integrated with Salesforce Asset Lifecycle Management API.

---

## 🏗️ Architecture

```
Member Requests Freeze
        ↓
FreezeRequestService.submitFreezeRequest(assetId, dates, reason)
        ↓
FreezeEligibilityService validates (8+ business rules)
        ↓
Decision: AUTO_APPROVE / REQUIRES_APPROVAL / AUTO_DENY
        ↓
FreezeAmendmentService.createFreezeAmendment()
        ↓
Asset Lifecycle Management API:
  POST /asset-management/assets/{assetId}/actions/change
        ↓
RCA Automatically Creates:
  • AssetStatePeriod (quantity=0 during freeze)
  • AssetAction (category: "Membership Freeze")
  • AssetActionSource (links to FreezeRequest)
  • Adjustment OrderItems
  • Billing adjustments (stops invoices)
        ↓
Asset.Freeze_Status__c = 'Frozen'
        ↓
Daily Scheduler:
  • Activates pending freezes (creates amendments)
  • Ends active freezes (restores quantity)
        ↓
Asset.Freeze_Status__c = 'None'
```

---

## 🔧 Key Components

### 1. Custom Objects

**FreezeRequest__c**
- Tracks all freeze requests
- Fields: Status, Decision Type, Dates, Reason, Amendment ID
- Links to Asset via lookup

**Freeze_Rules__mdt** (Custom Metadata)
- Configurable business rules
- 5 rules: Min age, max freezes, duration limits, approval threshold

### 2. Custom Fields

**Asset.Freeze_Status__c** (Picklist)
- Values: None, Freeze_Pending, Frozen, Freeze_Ending
- Tracks current freeze state
- No need for asset actions via API!

**Asset Fields:**
- Current_Freeze_Request__c (Lookup)
- Total_Freeze_Days__c (Number)
- Last_Freeze_End_Date__c (Date)

**Product2 Fields:**
- Allows_Freezes__c (Checkbox)
- Apply_Freeze_Fee__c (Checkbox)
- Freeze_Fee_Amount__c (Currency)

**Account Fields:**
- Past_Due_Balance__c (Currency)

### 3. Apex Classes (9)

**FreezeRequestService** - Main API
- submitFreezeRequest() - Entry point
- approveFreezeRequest() - Manual approval
- denyFreezeRequest() - Manual deny
- cancelFreezeRequest() - Cancel before start
- endFreezeEarly() - End before scheduled

**FreezeEligibilityService** - Business Rules Engine
- evaluateFreeze() - Checks 8+ rules
- Returns: AUTO_APPROVE, REQUIRES_APPROVAL, or AUTO_DENY

**FreezeAmendmentService** - RCA Integration ✨
- createFreezeAmendment() - Calls Asset Lifecycle API
- endFreezeAmendment() - Restores asset
- Uses: `/asset-management/assets/{assetId}/actions/change`

**FreezeAssetLifecycleService** - Status Management
- updateAssetStatus() - Updates Freeze_Status__c
- activatePendingFreezes() - Daily job
- endActiveFreezes() - Daily job

**FreezeLifecycleScheduler** - Daily Automation
- Runs at midnight
- Activates/ends freezes automatically

---

## 🌐 Asset Lifecycle Management API Integration

### Create Freeze Amendment

**Endpoint:**
```
POST /services/data/v60.0/asset-management/assets/{assetId}/actions/change
```

**Request Body:**
```json
{
  "assetStatePeriods": [{
    "startDate": "2026-01-01T09:00:00-08:00",
    "endDate": "2026-01-15T08:59:59-08:00",
    "quantity": 0.0,
    "mrr": 0.00,
    "amount": 0.00
  }],

  "assetAction": {
    "category": "Membership Freeze",
    "actionDate": "2025-12-20T09:00:00-08:00",
    "quantityChange": -1.0,
    "mrrChange": -100.00,
    "amount": 0.00
  },

  "assetActionSources": [{
    "transactionDate": "2025-12-20T09:00:00-08:00",
    "startDate": "2026-01-01T09:00:00-08:00",
    "endDate": "2026-01-15T08:59:59-08:00",
    "quantity": -1.0,
    "productAmount": 0.00,
    "referenceEntityItem": "FreezeRequest__c ID"
  }]
}
```

**What RCA Does Automatically:**
1. ✅ Creates AssetStatePeriod with quantity=0
2. ✅ Creates AssetAction record
3. ✅ Creates AssetActionSource record
4. ✅ Creates adjustment OrderItems
5. ✅ Stops billing for the period
6. ✅ Tracks MRR changes
7. ✅ Updates Asset.Amount

### End Freeze Amendment

**Endpoint:** (Same)
```
POST /services/data/v60.0/asset-management/assets/{assetId}/actions/change
```

**Request Body:**
```json
{
  "assetStatePeriods": [{
    "startDate": "2026-01-10T09:00:00-08:00",
    "endDate": "2026-01-31T08:59:59-08:00",
    "quantity": 1.0,
    "mrr": 100.00,
    "amount": 2100.00
  }],

  "assetAction": {
    "category": "Membership Freeze Ended",
    "actionDate": "2026-01-10T09:00:00-08:00",
    "quantityChange": 1.0,
    "mrrChange": 100.00,
    "amount": 2100.00
  },

  "assetActionSources": [{
    "transactionDate": "2026-01-10T09:00:00-08:00",
    "startDate": "2026-01-10T09:00:00-08:00",
    "endDate": "2026-01-31T08:59:59-08:00",
    "quantity": 1.0,
    "productAmount": 2100.00,
    "referenceEntityItem": "FreezeRequest__c ID"
  }]
}
```

---

## 📋 Business Rules

### Standard Gym Industry Rules (Configurable)

| Rule | Default | Where |
|------|---------|-------|
| Min Membership Age | 30 days | Freeze_Rules__mdt |
| Max Freezes Per Year | 2 | Freeze_Rules__mdt |
| Min Freeze Duration | 7 days | Freeze_Rules__mdt |
| Max Freeze Duration | 90 days | Freeze_Rules__mdt |
| Approval Threshold | 60 days | Freeze_Rules__mdt |

### Eligibility Checks

1. ✅ Membership age ≥ 30 days
2. ✅ Freeze count < 2 per rolling 12 months
3. ✅ Duration: 7-90 days
4. ✅ No overlapping freezes
5. ✅ Asset has no active freeze (Freeze_Status__c = 'None')
6. ✅ Account in good standing (no past due)
7. ✅ Product allows freezes
8. ✅ Valid date range

### Decision Logic

```
IF (any check fails)
  → AUTO_DENY

ELSE IF (duration > 60 days OR 2nd freeze in 12mo)
  → REQUIRES_APPROVAL

ELSE
  → AUTO_APPROVE
```

---

## 🔄 Freeze Lifecycle States

### FreezeRequest__c.Status__c

- **Draft** - Initial creation
- **Pending** - Awaiting approval
- **Approved** - Approved, scheduled
- **Active** - Currently frozen
- **Completed** - Freeze ended
- **Denied** - Request rejected
- **Cancelled** - Cancelled before start

### Asset.Freeze_Status__c

- **None** - No freeze (default)
- **Freeze_Pending** - Approved, not started
- **Frozen** - Currently in freeze
- **Freeze_Ending** - About to end (optional)

---

## 🎯 Key Advantages

### No OrderItem Linking Required ✅
- Assets already created when Orders activate
- RCA API works directly with Assets
- No custom Asset__c field on OrderItem needed

### RCA Handles Everything Automatically ✅
- Creates AssetStatePeriods
- Creates AssetActions
- Creates AssetActionSources
- Creates adjustment OrderItems
- Adjusts billing
- Tracks MRR/ARR

### Simple Custom Field ✅
- Freeze_Status__c with built-in picklist values
- No need for Asset Actions via API
- No manual status management required

### Standard Asset Lifecycle API ✅
- Native Salesforce endpoint
- Supported in all RCA orgs
- Full audit trail via Asset History

---

## 📊 Reporting & Analytics

### Available via Asset Objects

**AssetStatePeriod**
- Query freeze periods: `WHERE Quantity = 0`
- Calculate total freeze time
- Track MRR impact

**AssetAction**
- Query by category: `WHERE Category = 'Membership Freeze'`
- Count freezes per member
- Track freeze trends

**AssetActionSource**
- Link back to FreezeRequest__c via `ReferenceEntityItem`
- Full traceability

---

## 🚀 Deployment Status

```
✅ Custom Objects: Deployed
✅ Custom Fields: Deployed (including Freeze_Status__c)
✅ Apex Classes: Deployed (9 classes)
✅ Triggers: Deployed
✅ Freeze Rules: Configured (5 rules)
✅ Products: Configured (100 products)
✅ Daily Job: Scheduled
✅ Asset Lifecycle API: Integrated
```

---

## 🧪 Testing

### Test via Apex

```apex
// Get an active asset
Asset testAsset = [SELECT Id FROM Asset WHERE Status = 'Active' LIMIT 1];

// Submit freeze request
FreezeRequestService.FreezeRequestResult result =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        Date.today().addDays(7),   // Start in 1 week
        Date.today().addDays(21),  // 14-day freeze
        'Travel',
        'Going on vacation'
    );

System.debug('Decision: ' + result.decision);
// Expected: AUTO_APPROVED

// Check Asset Freeze Status
Asset updated = [SELECT Freeze_Status__c FROM Asset WHERE Id = :testAsset.Id];
System.debug('Freeze Status: ' + updated.Freeze_Status__c);
// Expected: Freeze_Pending
```

### Verify Asset Lifecycle Changes

```apex
// Check AssetStatePeriods
List<AssetStatePeriod> periods = [
    SELECT StartDate, EndDate, Quantity, Mrr, Amount
    FROM AssetStatePeriod
    WHERE AssetId = :testAsset.Id
    ORDER BY StartDate DESC
    LIMIT 5
];
for (AssetStatePeriod p : periods) {
    System.debug(p.StartDate + ' to ' + p.EndDate + ': Qty=' + p.Quantity);
}

// Check AssetActions
List<AssetAction> actions = [
    SELECT Category, ActionDate, QuantityChange, MrrChange
    FROM AssetAction
    WHERE AssetId = :testAsset.Id
    AND Category = 'Membership Freeze'
];
System.debug('Freeze actions: ' + actions.size());
```

---

## 📖 API Documentation Reference

**Asset Lifecycle Management:**
- Generate Asset: `/asset-management/assets/actions/generate`
- Change Asset: `/asset-management/assets/{id}/actions/change`
- Cancel Asset: `/asset-management/assets/{id}/actions/cancel`

**Salesforce Documentation:**
- [Asset Lifecycle Management Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.industries_api_reference.meta/industries_api_reference/connect_resources_asset_lifecycle.htm)

---

## ✅ Summary

**What We Built:**
- Complete freeze management system
- Integrated with native Asset Lifecycle Management API
- Automatic billing adjustment via RCA
- Custom Freeze_Status__c field (no asset actions needed!)
- Daily automation
- Configurable business rules
- Full audit trail

**No Manual Steps Required:**
- ❌ No OrderItem.Asset__c linking
- ❌ No manual OrderItem management
- ❌ No custom amendment logic
- ✅ RCA handles everything automatically!

**Production Ready:** 🚀

The system is fully deployed and ready to manage membership freezes at Equinox!
