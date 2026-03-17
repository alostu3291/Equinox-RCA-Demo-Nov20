# Equinox Freeze Management - Deployment Guide

## Overview
This guide walks you through deploying the complete freeze management system to your Salesforce org.

---

## Prerequisites

1. **Salesforce CLI** installed
2. **Org authenticated** (`sf org login web`)
3. **Revenue Cloud Advanced (RCA)** configured
4. **Asset Management** enabled
5. **OrderItem.BillingFrequency2__c** field available (RCA standard)

---

## Step 1: Deploy Data Model

Deploy custom objects, fields, and metadata:

```bash
# From project root
sf project deploy start -m "CustomObject:FreezeRequest__c,CustomObject:Freeze_Rules__mdt"

# Deploy custom fields
sf project deploy start -d force-app/main/default/objects/FreezeRequest__c/fields
sf project deploy start -d force-app/main/default/objects/Asset/fields/Current_Freeze_Request__c.field-meta.xml
sf project deploy start -d force-app/main/default/objects/Asset/fields/Total_Freeze_Days__c.field-meta.xml
sf project deploy start -d force-app/main/default/objects/Asset/fields/Last_Freeze_End_Date__c.field-meta.xml
sf project deploy start -d force-app/main/default/objects/Product2/fields/Allows_Freezes__c.field-meta.xml
sf project deploy start -d force-app/main/default/objects/Product2/fields/Apply_Freeze_Fee__c.field-meta.xml
sf project deploy start -d force-app/main/default/objects/Product2/fields/Freeze_Fee_Amount__c.field-meta.xml
sf project deploy start -d force-app/main/default/objects/Account/fields/Past_Due_Balance__c.field-meta.xml

# Deploy custom metadata records
sf project deploy start -d force-app/main/default/customMetadata
```

**OR use the package manifest:**

```bash
sf project deploy start -x manifest/freeze-management-package.xml
```

---

## Step 2: Add Asset Status Picklist Values

You need to manually add freeze-related status values to the Asset.Status picklist:

1. Setup → Object Manager → Asset → Fields & Relationships → Status
2. Click **New** to add picklist values:
   - `Freeze_Pending`
   - `Frozen`
   - `Freeze_Ending` (optional)

---

## Step 3: Deploy Apex Classes

```bash
sf project deploy start -m "ApexClass:FreezeEligibilityService,ApexClass:FreezeAmendmentService,ApexClass:FreezeAssetLifecycleService,ApexClass:FreezeRequestService,ApexClass:FreezeLifecycleScheduler"
```

**Verify deployment:**
```bash
sf apex list class --json | grep Freeze
```

---

## Step 4: Configure Named Credential (RCA API)

The amendment service needs to call the PlaceTransaction API. If you don't already have it:

1. Setup → Named Credentials
2. Create **External Credential** named `Salesforce_Same_Org`
3. Create **Named Credential** with:
   - **Label:** Salesforce Same Org
   - **URL:** `{your-instance-url}`
   - **Authentication:** Named Principal / OAuth 2.0

**Note:** If you already have a Named Credential from your PlaceTransaction setup, update the endpoint in `FreezeAmendmentService.cls`:

```apex
String endpoint = 'callout:YOUR_NAMED_CREDENTIAL/services/apexrest/rca/placetransaction';
```

---

## Step 5: Schedule Daily Job

Run this in Execute Anonymous to schedule the daily freeze lifecycle job:

```apex
// Schedule freeze lifecycle management to run daily at midnight
String jobId = FreezeLifecycleScheduler.scheduleDaily();
System.debug('Scheduled job ID: ' + jobId);
```

**Verify:**
1. Setup → Scheduled Jobs
2. Look for job named "Freeze Lifecycle Daily"

---

## Step 6: Configure Product Freeze Settings

Update your membership products to allow freezes:

```apex
// Execute Anonymous - Set all products to allow freezes
List<Product2> products = [SELECT Id FROM Product2 WHERE Family = 'Membership'];
for (Product2 p : products) {
    p.Allows_Freezes__c = true;
    // Optional: Set freeze fee
    // p.Apply_Freeze_Fee__c = true;
    // p.Freeze_Fee_Amount__c = 10.00;
}
update products;
```

---

## Step 7: Test the System

Run the test script:

```bash
sf apex run -f scripts/TestFreezeManagement.apex
```

**Expected output:**
- ✅ Auto-approved freeze created
- ✅ Requires-approval freeze created
- ✅ Auto-denied freeze rejected
- ✅ Asset status updated correctly

---

## Step 8: Create Approval Process (Optional)

If you want manager approval for complex freeze requests:

### Manual Setup:

1. Setup → Approval Processes → New Approval Process → FreezeRequest__c
2. **Name:** Freeze Request Approval
3. **Entry Criteria:**
   - Decision_Type__c = 'REQUIRES_APPROVAL'
   - Status__c = 'Pending'
4. **Approver:** Queue or Role (e.g., Membership_Managers)
5. **Final Approval Actions:**
   - Apex: Call `FreezeRequestService.approveFreezeRequest(Id freezeRequestId)`
6. **Final Rejection Actions:**
   - Apex: Call `FreezeRequestService.denyFreezeRequest(Id freezeRequestId, String reason)`

---

## Step 9: Verify RCA Integration

Test that amendments are created correctly:

```apex
// Get a test asset
Asset testAsset = [SELECT Id FROM Asset WHERE Status = 'Active' LIMIT 1];

// Submit freeze request
FreezeRequestService.FreezeRequestResult result =
    FreezeRequestService.submitFreezeRequest(
        testAsset.Id,
        Date.today(),
        Date.today().addDays(14),
        'Test',
        'Testing freeze creation'
    );

System.debug('Result: ' + result.success);
System.debug('Decision: ' + result.decision);

// Check if amendment was created
FreezeRequest__c freeze = [
    SELECT Amendment_ID__c
    FROM FreezeRequest__c
    WHERE Id = :result.freezeRequest.Id
];
System.debug('Amendment ID: ' + freeze.Amendment_ID__c);
```

---

## Post-Deployment Configuration

### 1. Page Layouts

Add Freeze Request fields to Asset page layout:
- Current_Freeze_Request__c
- Total_Freeze_Days__c
- Last_Freeze_End_Date__c

### 2. List Views

Create useful list views for FreezeRequest__c:
- **Pending Approvals:** Status = Pending
- **Active Freezes:** Status = Active
- **Recent Completions:** Status = Completed, Last 30 days

### 3. Reports & Dashboards

Create reports:
- Freeze requests by status
- Freeze history by member
- Average freeze duration
- Approval/denial rates

---

## Troubleshooting

### Issue: "No active OrderItem found for this Asset"
**Solution:** Ensure Order is Activated and OrderItem.AssetId is populated

### Issue: "PlaceTransaction API error"
**Solution:**
1. Verify Named Credential is configured
2. Check endpoint URL in FreezeAmendmentService
3. Verify user has API permissions

### Issue: "Product does not allow freezes"
**Solution:** Set Product2.Allows_Freezes__c = true

### Issue: Scheduled job not running
**Solution:**
1. Check Setup → Scheduled Jobs
2. Verify job is Active
3. Check debug logs for errors

### Issue: Eligibility check fails
**Solution:**
1. Review Freeze_Rules__mdt records
2. Check field permissions on custom fields
3. Verify SOQL queries have access to related objects

---

## Rollback Plan

If you need to rollback:

```bash
# Remove scheduled job
sf apex run -f <(echo "
List<CronTrigger> jobs = [SELECT Id FROM CronTrigger WHERE CronJobDetail.Name = 'Freeze Lifecycle Daily'];
for (CronTrigger job : jobs) { System.abortJob(job.Id); }
")

# Delete Apex classes
sf project delete source -m "ApexClass:FreezeEligibilityService,ApexClass:FreezeAmendmentService,ApexClass:FreezeAssetLifecycleService,ApexClass:FreezeRequestService,ApexClass:FreezeLifecycleScheduler"

# Delete custom object (will also delete all fields and records)
sf project delete source -m "CustomObject:FreezeRequest__c"

# Manually remove Asset/Product2/Account custom fields via Setup
```

---

## Security & Permissions

Create a Permission Set for freeze management:

1. Setup → Permission Sets → New
2. **Name:** Freeze Management
3. **Object Permissions:**
   - FreezeRequest__c: Read, Create, Edit, Delete
   - Asset: Read, Edit
   - Product2: Read
4. **Apex Classes:**
   - FreezeRequestService: Enabled
   - (Other classes are called internally)

Assign to users who manage freezes.

---

## Next Steps

1. ✅ Build UI components (LWC or Flow)
2. ✅ Create member self-service portal
3. ✅ Add email notifications
4. ✅ Create manager approval queue
5. ✅ Build reporting dashboards
6. ✅ Write comprehensive test classes

---

## Support

For issues or questions:
1. Review debug logs in Developer Console
2. Check this deployment guide
3. Review `docs/FREEZE-MANAGEMENT-DESIGN.md`

---

## Deployment Checklist

- [ ] Custom objects deployed
- [ ] Custom fields deployed
- [ ] Custom metadata deployed
- [ ] Asset Status picklist values added
- [ ] Apex classes deployed
- [ ] Named Credential configured
- [ ] Scheduled job created
- [ ] Products configured (Allows_Freezes__c)
- [ ] Test script run successfully
- [ ] Page layouts updated
- [ ] Approval process created (if needed)
- [ ] Permissions assigned
- [ ] Documentation reviewed by team
