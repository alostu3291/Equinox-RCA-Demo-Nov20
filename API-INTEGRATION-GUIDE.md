# Asset Lifecycle Management API - Integration Guide

## 🎯 Quick Reference

Your freeze management system uses Salesforce's **Asset Lifecycle Management API** to manage membership freezes.

---

## 📡 API Endpoint

```
POST /services/data/v60.0/asset-management/assets/{assetId}/actions/change
```

**Authentication:** Named Credential `Salesforce_Same_Org`

---

## 🔄 Freeze Flow

### 1. Member Requests Freeze

```apex
FreezeRequestService.FreezeRequestResult result =
    FreezeRequestService.submitFreezeRequest(
        assetId,
        Date.today().addDays(7),
        Date.today().addDays(21),
        'Travel',
        'Vacation'
    );
```

### 2. System Creates Amendment

**API Call:**
```http
POST /services/data/v60.0/asset-management/assets/02iXXXXXXXXXXX/actions/change
Content-Type: application/json

{
  "assetStatePeriods": [{
    "startDate": "2026-01-07T09:00:00-08:00",
    "endDate": "2026-01-21T08:59:59-08:00",
    "quantity": 0.0,
    "mrr": 0.00,
    "amount": 0.00
  }],

  "assetAction": {
    "category": "Membership Freeze",
    "actionDate": "2025-12-31T09:00:00-08:00",
    "quantityChange": -1.0,
    "mrrChange": -100.00,
    "amount": 0.00
  },

  "assetActionSources": [{
    "transactionDate": "2025-12-31T09:00:00-08:00",
    "startDate": "2026-01-07T09:00:00-08:00",
    "endDate": "2026-01-21T08:59:59-08:00",
    "quantity": -1.0,
    "productAmount": 0.00,
    "referenceEntityItem": "a0XXXXXXXXXX"
  }]
}
```

### 3. RCA Automatically Creates

✅ **AssetStatePeriod** - Quantity=0 for freeze dates
✅ **AssetAction** - Records the freeze action
✅ **AssetActionSource** - Links to FreezeRequest
✅ **Adjustment OrderItems** - Billing adjustments
✅ **Stops Invoicing** - No charges during freeze

---

## 📊 API Request Structure

### Asset State Periods

Defines the time period and quantities:

```json
"assetStatePeriods": [{
  "startDate": "ISO-8601 DateTime",    // When period starts
  "endDate": "ISO-8601 DateTime",      // When period ends
  "quantity": 0.0,                      // 0 = frozen, >0 = active
  "mrr": 0.00,                         // Monthly recurring revenue
  "amount": 0.00                        // Total amount for period
}]
```

**For Freeze:** Set `quantity = 0.0`
**For Restore:** Set `quantity = original value`

### Asset Action

Describes what changed:

```json
"assetAction": {
  "category": "Membership Freeze",      // Action category
  "actionDate": "ISO-8601 DateTime",    // When action occurred
  "quantityChange": -1.0,               // Change in quantity
  "mrrChange": -100.00,                 // Change in MRR
  "amount": 0.00                        // Transaction amount
}
```

**Categories:**
- `Membership Freeze` - Starting a freeze
- `Membership Freeze Ended` - Ending a freeze
- `Initial Sale` - Original asset creation
- `Upsells` - Quantity increase
- `Cancellations` - Permanent cancellation

### Asset Action Sources

Links back to source transaction:

```json
"assetActionSources": [{
  "transactionDate": "ISO-8601 DateTime",  // Transaction date
  "startDate": "ISO-8601 DateTime",        // Effective start
  "endDate": "ISO-8601 DateTime",          // Effective end
  "quantity": -1.0,                        // Quantity change
  "productAmount": 0.00,                   // Amount
  "referenceEntityItem": "FreezeReq ID"    // Link to FreezeRequest__c
}]
```

---

## 🔧 Implementation Details

### Date Format

**Required:** ISO 8601 with timezone

```apex
// Apex helper method
private static String formatDateTime(Date d) {
    Datetime dt = Datetime.newInstance(d, Time.newInstance(9, 0, 0, 0));
    return dt.format('yyyy-MM-dd\'T\'HH:mm:ssXXX');
}

// Examples:
// "2026-01-15T09:00:00-08:00" (PST)
// "2026-01-15T09:00:00-05:00" (EST)
// "2026-01-15T09:00:00+00:00" (UTC)
```

### Named Credential Setup

**Name:** `Salesforce_Same_Org`
**URL:** Your Salesforce instance URL
**Authentication:** OAuth 2.0 / Named Principal

**Apex Usage:**
```apex
String endpoint = 'callout:Salesforce_Same_Org/services/data/v60.0/asset-management/assets/'
                + assetId + '/actions/change';

HttpRequest req = new HttpRequest();
req.setEndpoint(endpoint);
req.setMethod('POST');
req.setHeader('Content-Type', 'application/json');
req.setBody(JSON.serialize(requestBody));
```

---

## 🧪 Testing the API

### 1. Manual Test via Workbench

```http
POST /services/data/v60.0/asset-management/assets/YOUR_ASSET_ID/actions/change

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
    "referenceEntityItem": "TEST123"
  }]
}
```

### 2. Verify Results

```soql
-- Check Asset State Periods
SELECT Id, StartDate, EndDate, Quantity, Mrr, Amount
FROM AssetStatePeriod
WHERE AssetId = 'YOUR_ASSET_ID'
ORDER BY StartDate DESC

-- Check Asset Actions
SELECT Id, Category, ActionDate, QuantityChange, MrrChange
FROM AssetAction
WHERE AssetId = 'YOUR_ASSET_ID'
ORDER BY ActionDate DESC

-- Check Asset Action Sources
SELECT Id, TransactionDate, Quantity, ProductAmount, ReferenceEntityItem
FROM AssetActionSource
WHERE AssetId = 'YOUR_ASSET_ID'
```

---

## 🎯 API Response

**Success (200 OK):**
```json
{
  "assetId": "02iXXXXXXXXXXX",
  "assetStatePeriodIds": ["0rbXXXXXXXXXXX"],
  "assetActionId": "0rcXXXXXXXXXXX",
  "assetActionSourceIds": ["0rdXXXXXXXXXXX"],
  "success": true
}
```

**Error (400/500):**
```json
{
  "message": "Error description",
  "errorCode": "ERROR_CODE",
  "fields": []
}
```

---

## 🔍 Common Issues

### Issue: "Asset not found"
**Solution:** Verify Asset ID exists and is active

### Issue: "Invalid date format"
**Solution:** Use ISO 8601 with timezone: `yyyy-MM-dd'T'HH:mm:ssXXX`

### Issue: "Overlapping periods"
**Solution:** Asset State Periods cannot overlap - end previous period before starting new one

### Issue: "Named Credential not authenticated"
**Solution:** Setup → Named Credentials → Authenticate

---

## 📖 Salesforce Documentation

**Asset Lifecycle Management API:**
https://developer.salesforce.com/docs/atlas.en-us.industries_api_reference.meta/industries_api_reference/connect_resources_asset_lifecycle.htm

**Key Endpoints:**
- **Generate Asset:** `/asset-management/assets/actions/generate`
- **Change Asset:** `/asset-management/assets/{id}/actions/change`
- **Cancel Asset:** `/asset-management/assets/{id}/actions/cancel`

---

## 🚀 Integration Status

```
✅ FreezeAmendmentService deployed
✅ Uses correct Asset Lifecycle Management API
✅ Formats dates correctly (ISO 8601)
✅ Creates proper asset state periods
✅ Links to FreezeRequest__c via referenceEntityItem
✅ Handles freeze start and end
```

---

## 💡 Pro Tips

1. **Always Test in Sandbox First**
   - Asset amendments are permanent
   - Test with a non-production asset

2. **Monitor API Limits**
   - Counts against daily API call limits
   - Use batch processing for multiple freezes

3. **Track Reference Entity**
   - Always populate `referenceEntityItem` with FreezeRequest ID
   - Enables traceability and audit trail

4. **Validate Dates**
   - Ensure start < end
   - Minimum period: 24 hours
   - Use consistent timezone

5. **Check Asset State**
   - Query current AssetStatePeriods before amending
   - Avoid overlapping periods

---

## ✅ You're Ready!

The freeze management system is fully integrated with Asset Lifecycle Management API and ready to use! 🎉
