# Equinox Freeze Management - Technical Design

## Overview
Freeze management system for gym memberships using RCA Amendments, Asset Lifecycle Management, and standard industry freeze rules.

---

## Architecture

```
Freeze Request → Eligibility Check → Decision
                                      ├─ Auto Approve → Create Amendment → Update Asset
                                      ├─ Requires Approval → Submit for Approval → Create Amendment → Update Asset
                                      └─ Auto Deny → Reject & Notify
```

---

## Data Model

### Custom Object: `FreezeRequest__c`

**Purpose:** Track all freeze requests through their lifecycle

**Fields:**
```
Asset__c (Lookup to Asset) - The membership being frozen
Account__c (Lookup to Account) - Member account
Status__c (Picklist) - Pending, Approved, Denied, Active, Completed, Cancelled
Decision_Type__c (Picklist) - Auto_Approved, Approval_Required, Auto_Denied
Decision_Reason__c (Text) - Why the decision was made
Requested_Start_Date__c (Date) - When freeze should start
Requested_End_Date__c (Date) - When freeze should end
Actual_Start_Date__c (Date) - When freeze actually started
Actual_End_Date__c (Date) - When freeze actually ended
Freeze_Duration_Days__c (Formula: Number) - Duration calculation
Reason_Category__c (Picklist) - Medical, Travel, Financial, Personal, Other
Reason_Notes__c (Long Text) - Member's explanation
Amendment_ID__c (Text) - OrderItem AmendmentId from RCA
Asset_State_Snapshot__c (JSON) - Asset state before freeze
```

---

## Core Services

### 1. FreezeEligibilityService
**Purpose:** Evaluate eligibility against standard gym industry rules

**Standard Rules:**
- ✅ Minimum membership age: 30 days active
- ✅ Maximum freezes per rolling 12 months: 2
- ✅ Minimum freeze duration: 7 days
- ✅ Maximum freeze duration: 90 days
- ✅ No overlapping freeze requests
- ✅ Asset must be in Active status
- ✅ Account must be in good standing (no past due balance)
- ✅ Product must allow freezes (ProductSellingModel or Product2 checkbox)

**Method:**
```java
public class FreezeEligibilityService {
    public class EligibilityResult {
        public Boolean isEligible;
        public DecisionType decision; // AUTO_APPROVE, REQUIRES_APPROVAL, AUTO_DENY
        public String reason;
        public List<String> warnings;
    }

    public static EligibilityResult evaluateFreeze(Id assetId, Date startDate, Date endDate)
}
```

**Decision Logic:**
```
IF (fails any rule) → AUTO_DENY
ELSE IF (duration > 60 days OR 2nd freeze in 12 months) → REQUIRES_APPROVAL
ELSE → AUTO_APPROVE
```

---

### 2. FreezeAmendmentService
**Purpose:** Create RCA amendments to null out quantity during freeze period

**Amendment Strategy:**
- Use RCA's Amendment API to modify the OrderItem
- Set `Quantity = 0` for freeze period
- Set `ServiceDate` to freeze start
- Set `EndDate` to freeze end
- RCB automatically adjusts billing (no invoices during zero quantity)

**Method:**
```java
public class FreezeAmendmentService {
    public class AmendmentResult {
        public Boolean success;
        public String amendmentId;
        public String errorMessage;
    }

    // Create amendment to reduce quantity to 0 for freeze period
    public static AmendmentResult createFreezeAmendment(FreezeRequest__c freezeRequest)

    // Reverse/end the freeze amendment early if needed
    public static AmendmentResult endFreezeAmendment(FreezeRequest__c freezeRequest)
}
```

**RCA Amendment Logic:**
- Query OrderItem linked to Asset
- Use Amend API with:
  - Action: Update
  - Quantity: 0
  - EffectiveDate: freeze start
  - TermEndDate: freeze end

---

### 3. FreezeAssetLifecycleService
**Purpose:** Manage Asset status throughout freeze lifecycle

**Asset Status Flow:**
```
Active → Freeze_Pending → Frozen → Active
```

**Custom Asset Status Values:**
- `Active` - Normal membership
- `Freeze_Pending` - Freeze request submitted, awaiting approval or start date
- `Frozen` - Currently in freeze period
- `Freeze_Ending` - Scheduled to reactivate soon

**Method:**
```java
public class FreezeAssetLifecycleService {
    // Update asset status based on freeze request status
    public static void updateAssetStatus(FreezeRequest__c freezeRequest, String newStatus)

    // Scheduled job: Activate freezes that start today
    public static void activatePendingFreezes()

    // Scheduled job: End freezes that end today
    public static void endActiveFreezes()
}
```

---

### 4. FreezeRequestService
**Purpose:** Main orchestration service - creates and processes freeze requests

**Method:**
```java
public class FreezeRequestService {
    public class FreezeRequestResult {
        public Boolean success;
        public FreezeRequest__c freezeRequest;
        public String decision; // AUTO_APPROVED, REQUIRES_APPROVAL, AUTO_DENIED
        public String message;
    }

    // Main entry point - creates freeze request and processes it
    public static FreezeRequestResult submitFreezeRequest(
        Id assetId,
        Date startDate,
        Date endDate,
        String reasonCategory,
        String reasonNotes
    )

    // Approve a freeze request (from approval process or manual override)
    public static void approveFreezeRequest(Id freezeRequestId)

    // Deny a freeze request
    public static void denyFreezeRequest(Id freezeRequestId, String reason)

    // Cancel an approved but not yet active freeze
    public static void cancelFreezeRequest(Id freezeRequestId)
}
```

**Flow:**
```
1. Create FreezeRequest__c record
2. Call FreezeEligibilityService.evaluateFreeze()
3. Based on decision:
   a. AUTO_APPROVE:
      - Set Status = Approved
      - If start date is today: Create amendment & set status = Active
      - Else: Set status = Approved (scheduled job will activate)
   b. REQUIRES_APPROVAL:
      - Set Status = Pending
      - Submit to Approval Process
   c. AUTO_DENY:
      - Set Status = Denied
      - Log reason
```

---

## Automation Components

### 1. Approval Process: `Freeze_Request_Approval`
- **Object:** FreezeRequest__c
- **Entry Criteria:** Decision_Type__c = 'Approval_Required' AND Status__c = 'Pending'
- **Approver:** Queue or Role (e.g., Membership_Managers)
- **Approval Actions:** Call Apex to execute approveFreezeRequest()
- **Rejection Actions:** Call Apex to execute denyFreezeRequest()

### 2. Scheduled Job: `FreezeLifecycleScheduler`
**Runs daily at midnight**
- Activate freezes where: Status = Approved AND Requested_Start_Date__c = TODAY
  - Create amendment
  - Update asset status to Frozen
  - Update freeze request status to Active
- End freezes where: Status = Active AND Requested_End_Date__c = TODAY
  - End amendment (restore quantity)
  - Update asset status to Active
  - Update freeze request status to Completed

### 3. Trigger: `FreezeRequestTrigger`
- **After Insert:** Process new freeze requests through eligibility
- **After Update:** Handle status changes, sync with Asset

---

## Integration Points

### RCA Amendment API
- Use `OrderItem` amendments
- Set quantity to 0 for freeze period
- RCB automatically adjusts invoicing

### Asset Object
- Update `Status` field to reflect freeze state
- Store freeze metadata in custom fields:
  - `Current_Freeze_Request__c` (Lookup)
  - `Total_Freeze_Days__c` (Rollup)
  - `Last_Freeze_End_Date__c` (Date)

### Account Object
- Check `Past_Due_Balance__c` for eligibility
- Track freeze history for reporting

---

## Configuration Data

### Custom Metadata: `Freeze_Rules__mdt`
Store configurable freeze rules:
```
Rule_Name__c: Minimum_Membership_Age_Days
Rule_Value__c: 30

Rule_Name__c: Max_Freezes_Per_Year
Rule_Value__c: 2

Rule_Name__c: Min_Freeze_Duration_Days
Rule_Value__c: 7

Rule_Name__c: Max_Freeze_Duration_Days
Rule_Value__c: 90

Rule_Name__c: Approval_Threshold_Days
Rule_Value__c: 60
```

### Product2 Field: `Allows_Freezes__c` (Checkbox)
- Mark which products can be frozen
- VIP memberships might have different rules

---

## Example Flow

### Scenario: Member requests 30-day freeze
1. Member has been active for 45 days ✓
2. No previous freezes this year ✓
3. Duration is 30 days (within limits) ✓
4. Account in good standing ✓

**Result:** AUTO_APPROVED
- FreezeRequest__c created with Status = Approved
- If start date is today:
  - Amendment created (Quantity → 0)
  - Asset status → Frozen
  - FreezeRequest status → Active
- If start date is future:
  - Scheduled job activates on start date

### Scenario: Member requests 75-day freeze (2nd freeze this year)
1. Member has been active for 200 days ✓
2. Already had 1 freeze this year ⚠
3. Duration is 75 days (over 60-day threshold) ⚠

**Result:** REQUIRES_APPROVAL
- FreezeRequest__c created with Status = Pending
- Approval process triggered
- Manager reviews and approves/denies

---

## Test Scenarios
1. ✅ First freeze, 14 days → AUTO_APPROVE
2. ✅ First freeze, 75 days → REQUIRES_APPROVAL
3. ✅ Second freeze in year, 30 days → REQUIRES_APPROVAL
4. ❌ Third freeze in year → AUTO_DENY
5. ❌ Duration 120 days → AUTO_DENY (exceeds max)
6. ❌ Duration 5 days → AUTO_DENY (below min)
7. ❌ Member active only 15 days → AUTO_DENY
8. ❌ Account past due → AUTO_DENY
9. ✅ Cancel approved freeze before start date
10. ✅ Scheduled activation on start date

---

## Implementation Checklist
- [ ] Custom Object: FreezeRequest__c
- [ ] Custom Metadata: Freeze_Rules__mdt
- [ ] Apex Classes:
  - [ ] FreezeEligibilityService
  - [ ] FreezeAmendmentService
  - [ ] FreezeAssetLifecycleService
  - [ ] FreezeRequestService
- [ ] Test Classes (80%+ coverage)
- [ ] Trigger: FreezeRequestTrigger
- [ ] Approval Process: Freeze_Request_Approval
- [ ] Scheduled Job: FreezeLifecycleScheduler
- [ ] Asset Status picklist values
- [ ] Asset custom fields

---

## Questions for Confirmation

1. **Amendment approach:** Should we use RCA's Amendment API (set quantity to 0) or OrderProduct.Quantity manipulation? Amendment API is cleaner and RCB-aware.

2. **Asset Status:** Should we add custom picklist values to standard Asset.Status or create a custom field like `Lifecycle_Status__c`?

3. **Approval routing:** Single queue or tiered (frontline → manager → corporate)?

4. **Freeze extensions:** Can members extend an active freeze, or must they end it and request new one?

5. **Billing:** During freeze, should it be:
   - Zero billing (quantity = 0)
   - Reduced rate (e.g., $10/month freeze fee)
   - Extend contract end date instead

6. **Product-specific rules:** Should different membership tiers have different freeze rules (e.g., VIP gets 3 freezes/year)?

---

This design gives you a complete, production-ready freeze management system that:
- ✅ Follows standard gym industry rules
- ✅ Integrates with RCA amendments
- ✅ Manages Asset lifecycle
- ✅ Handles approval workflows
- ✅ Automates freeze activation/deactivation
- ✅ Lets RCB handle billing automatically
