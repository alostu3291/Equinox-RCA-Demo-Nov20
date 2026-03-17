# Freeze Management - Quick Reference Card

## 🚀 One-Command Setup

```bash
sf apex run --file scripts/complete-freeze-setup.apex
```

This does everything: verify status, configure products, link OrderItems, schedule job, verify system.

---

## 📋 Individual Setup Commands

### 1. Verify Asset Status Values
```bash
sf apex run --file scripts/setup-asset-status-values.apex
```
Checks for `Freeze_Pending` and `Frozen` status values.

### 2. Configure Products
```bash
sf apex run --file scripts/configure-products-for-freezes.apex
```
Enables freezes on all products.

### 3. Link OrderItems to Assets
```bash
sf apex run --file scripts/link-existing-orderitems.apex
```
Backfills existing data with batch job.

---

## 🧪 Test the System

```bash
sf apex run --file scripts/TestFreezeManagement.apex
```

Expected: Auto-approve, requires-approval, auto-deny scenarios.

---

## 💻 Common Code Snippets

### Submit Freeze Request
```apex
FreezeRequestService.FreezeRequestResult result =
    FreezeRequestService.submitFreezeRequest(
        assetId,                    // Asset ID
        Date.today().addDays(7),    // Start date
        Date.today().addDays(21),   // End date
        'Travel',                   // Reason
        'Going on vacation'         // Notes
    );

System.debug('Decision: ' + result.decision);
System.debug('Success: ' + result.success);
```

### Approve Pending Request
```apex
FreezeRequestService.approveFreezeRequest(freezeRequestId);
```

### Deny Request
```apex
FreezeRequestService.denyFreezeRequest(freezeRequestId, 'Not eligible');
```

### Cancel Approved Request
```apex
FreezeRequestService.cancelFreezeRequest(freezeRequestId);
```

### End Active Freeze Early
```apex
FreezeRequestService.endFreezeEarly(freezeRequestId);
```

---

## 🔍 Verification Queries

### Check Freeze Rules
```apex
List<Freeze_Rules__mdt> rules = [SELECT Rule_Name__c, Rule_Value__c FROM Freeze_Rules__mdt];
for (Freeze_Rules__mdt rule : rules) {
    System.debug(rule.Rule_Name__c + ': ' + rule.Rule_Value__c);
}
```

### Check Products
```apex
Integer freezeEnabled = [SELECT COUNT() FROM Product2 WHERE Allows_Freezes__c = true];
System.debug('Products with freezes enabled: ' + freezeEnabled);
```

### Check OrderItem Links
```apex
Integer linked = [SELECT COUNT() FROM OrderItem WHERE Asset__c != null];
Integer unlinked = [SELECT COUNT() FROM OrderItem WHERE Asset__c = null AND Order.Status = 'Activated'];
System.debug('Linked: ' + linked + ', Unlinked: ' + unlinked);
```

### Check Scheduled Job
```apex
List<CronTrigger> jobs = [
    SELECT Id, CronJobDetail.Name, NextFireTime, State
    FROM CronTrigger
    WHERE CronJobDetail.Name = 'Freeze Lifecycle Daily'
];
if (!jobs.isEmpty()) {
    System.debug('Job scheduled, next run: ' + jobs[0].NextFireTime);
}
```

---

## 📊 Freeze Rules

| Rule | Default | Change Via |
|------|---------|------------|
| Min Membership Age | 30 days | Custom Metadata |
| Max Freezes/Year | 2 | Custom Metadata |
| Min Freeze Duration | 7 days | Custom Metadata |
| Max Freeze Duration | 90 days | Custom Metadata |
| Approval Threshold | 60 days | Custom Metadata |

**Edit:** Setup → Custom Metadata Types → Freeze Rules → Manage Records

---

## 🔄 Freeze Status Flow

```
Draft → Pending (if approval needed)
  ↓
Approved → Active (on start date) → Completed
  ↓
Denied / Cancelled
```

---

## 🏛️ Architecture

```
Member Request
    ↓
FreezeRequestService.submitFreezeRequest()
    ↓
FreezeEligibilityService.evaluateFreeze()
    ↓
Decision: AUTO_APPROVE / REQUIRES_APPROVAL / AUTO_DENY
    ↓
FreezeAmendmentService.createFreezeAmendment()
    ↓
PlaceTransaction API → OrderItem Quantity = 0
    ↓
RCB stops billing automatically
    ↓
FreezeAssetLifecycleService.updateAssetStatus()
    ↓
Daily scheduler reactivates on end date
```

---

## 📁 Key Files

**Documentation:**
- `DEPLOYMENT-SUMMARY.md` - This deployment
- `docs/FREEZE-DEPLOYMENT-GUIDE.md` - Full guide
- `docs/ORDERITEM-ASSET-LINKING.md` - Asset linking options

**Setup Scripts:**
- `scripts/complete-freeze-setup.apex` - All-in-one setup
- `scripts/setup-asset-status-values.apex` - Status check
- `scripts/configure-products-for-freezes.apex` - Product config
- `scripts/link-existing-orderitems.apex` - Backfill data

**Test Scripts:**
- `scripts/TestFreezeManagement.apex` - End-to-end test

**Apex Classes:**
- `FreezeRequestService` - Main API
- `FreezeEligibilityService` - Rules engine
- `FreezeAmendmentService` - RCA integration
- `FreezeAssetLifecycleService` - Asset management
- `FreezeLifecycleScheduler` - Daily automation

---

## ⚡ Quick Fixes

### "No active OrderItem found"
```apex
LinkOrderItemsToAssetsBatch batch = new LinkOrderItemsToAssetsBatch();
Database.executeBatch(batch, 200);
```

### "Product does not allow freezes"
```bash
sf apex run --file scripts/configure-products-for-freezes.apex
```

### Schedule Daily Job
```apex
FreezeLifecycleScheduler.scheduleDaily();
```

### Check Asset Status Values
```bash
sf apex run --file scripts/setup-asset-status-values.apex
```

---

## 🎯 Success Checklist

- [ ] Run complete-freeze-setup.apex
- [ ] Verify Asset status values exist
- [ ] All products configured
- [ ] OrderItems linked to Assets
- [ ] Daily job scheduled
- [ ] Test script passes
- [ ] Named Credential configured
- [ ] Asset trigger deployed

---

## 🆘 Support

**Setup:** Run `scripts/complete-freeze-setup.apex`

**Test:** Run `scripts/TestFreezeManagement.apex`

**Docs:** Check `/docs` folder

**Monitor:** Setup → Apex Jobs (for batch)

**Logs:** Developer Console → Logs
