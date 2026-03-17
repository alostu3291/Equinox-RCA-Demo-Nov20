# Freeze Management - Quick Start

## What We Built ✅

Complete freeze management system for Equinox gym memberships:
- Auto-approve/deny based on standard gym rules
- Manager approval workflow for complex cases
- RCA amendments via PlaceTransaction API
- Asset lifecycle management
- Scheduled jobs for activation/completion

---

## Deploy Now

```bash
# 1. Deploy everything
./scripts/deploy-freeze-management.sh

# 2. Add Asset status values manually
Setup → Asset → Status → Add: Freeze_Pending, Frozen

# 3. Schedule daily job
sf apex run -f scripts/schedule-freeze-job.apex

# 4. Test it
sf apex run -f scripts/TestFreezeManagement.apex
```

---

## How It Works

**Member submits freeze → Eligibility check → Decision:**
- **AUTO_APPROVE:** Simple freeze, activate immediately or schedule
- **REQUIRES_APPROVAL:** 60+ days or 2nd freeze → Manager reviews
- **AUTO_DENY:** Fails rules (too short, too many freezes, etc.)

**Amendments:**
- PlaceTransaction API sets Quantity = 0 during freeze
- RCB stops billing automatically
- Restores quantity when freeze ends

**Asset Lifecycle:**
- Active → Freeze_Pending → Frozen → Active
- Scheduled job runs daily at midnight

---

## Key Files

**Apex:**
- `FreezeRequestService.cls` - Main entry point
- `FreezeEligibilityService.cls` - Rules engine
- `FreezeAmendmentService.cls` - RCA integration
- `FreezeAssetLifecycleService.cls` - Status management
- `FreezeLifecycleScheduler.cls` - Daily automation

**Objects:**
- `FreezeRequest__c` - Tracks all freeze requests
- `Freeze_Rules__mdt` - Configurable rules

**Docs:**
- `docs/FREEZE-DEPLOYMENT-GUIDE.md` - Full deployment
- `docs/FREEZE-MANAGEMENT-DESIGN.md` - Technical design
- `docs/DATA-MODEL-COMPLETE.md` - All fields

---

## Usage Example

```apex
// Submit freeze request
FreezeRequestService.FreezeRequestResult result =
    FreezeRequestService.submitFreezeRequest(
        assetId,
        Date.today().addDays(7),  // Start
        Date.today().addDays(21), // End (14 days)
        'Travel',
        'Vacation'
    );

System.debug(result.decision); // AUTO_APPROVED
```

---

## Configuration

**Freeze Rules** (Custom Metadata):
- Min membership age: 30 days
- Max freezes/year: 2
- Duration: 7-90 days
- Approval threshold: 60 days

**Product Settings:**
- Allows_Freezes__c = true
- Apply_Freeze_Fee__c = true/false
- Freeze_Fee_Amount__c = 10.00

---

## Next Steps

1. ✅ Deploy & test
2. Build UI (LWC or Flow)
3. Create approval process
4. Member self-service portal
5. Email notifications
6. Reports & dashboards
