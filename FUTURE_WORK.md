# Future Work - Freeze Request System

## Current State - What Works ✅

**Freeze Request Wizard LWC:**
- Account page action allows users to select memberships (Assets with CurrentQuantity > 0)
- Date selection with validation (7-90 day freeze duration)
- Reason category and notes
- Successfully creates FreezeRequest records

**Backend Service (FreezeAmendmentQuoteService):**
- Creates FreezeRequest with Status: Approved
- Automatically creates amendment Quote with:
  - Proper naming: "Freeze Amendment Quote - {Account Name}"
  - QuoteAccountId (Account for Quote field)
  - Contact information (ContactId, Email, Phone)
  - Bill To information (Name, Street, City, State, PostalCode, Country)
  - Ship To information (Name, Street, City, State, PostalCode, Country)
- Creates 2 QuoteActions (freeze start and freeze end)
- Creates 2 QuoteLineItems:
  - Freeze start: Quantity change = -1 (reduces to 0)
  - Freeze end: Quantity change = +1 (restores to 1)
- Automatically reprices Quote asynchronously using PlaceSalesTransaction API
- Links Quote back to FreezeRequest via Amendment_ID__c field

**Permission Set:**
- Freeze_Management_User grants access to all components
- Assigned to user: trailsignup.efcbbf8f391db3@salesforce.com

---

## What's Missing - Required for Production 🚧

### 1. Subscription Integration (CRITICAL)
**Problem:** Current implementation uses Quote/QuoteLineItem/QuoteAction pattern but does NOT create or modify Subscriptions.

**What's needed:**
- Freeze requests need to work with **Subscriptions**, not just Quotes
- Subscriptions track start/end dates which are required for proper proration calculation
- When Quote is converted to Order, need to ensure Subscriptions are created/updated correctly
- May need to use SubscriptionActions instead of or in addition to QuoteActions

**Technical approach to investigate:**
- Research RCA Subscription amendment patterns
- Determine if QuoteLineItems automatically create SubscriptionActions on Order conversion
- May need to create Subscription records directly via API
- Review RCA documentation on subscription freeze/pause workflows

### 2. Start/End Date Tracking for Proration
**Problem:** Proration calculations require precise start and end dates on Subscriptions.

**What's needed:**
- Ensure freeze start date is set on the Subscription amendment
- Ensure freeze end date is set for restoration
- Verify proration logic calculates correctly:
  - Member pays for active days only
  - No billing during freeze period
  - Restoration resumes billing at correct proration

**Current implementation:**
- QuoteLineItem has StartDate field set (freezeRequest.Requested_Start_Date__c and Requested_End_Date__c)
- ServiceDate field also set on QuoteLineItems
- Need to verify these map correctly to Subscription dates on Order conversion

### 3. Tax Configuration
**Problem:** Tax needs to be turned off on products used for freeze amendments.

**What's needed:**
- Configure products to exclude tax during freeze periods
- Options:
  1. Product2 configuration: Set tax-exempt flag
  2. PricebookEntry configuration: Tax treatment
  3. QuoteLineItem override: Set Tax = 0 or TaxCode appropriately
  4. Order/OrderItem tax override

**Recommended approach:**
- Review Product2 records involved in freezes
- Determine if tax should be off permanently or only during freeze
- May need separate "Freeze Adjustment" products with tax disabled
- Document tax code/treatment to use

### 4. Quote to Order Conversion Flow
**Current state:** Quotes are created but conversion to Order is manual.

**What's needed:**
- Determine if Quote → Order conversion should be automatic or manual approval
- If automatic: Build Flow or trigger to convert Quote after repricing completes
- If manual: Document approval workflow
- Ensure Order conversion properly creates:
  - Asset State Periods (for freeze tracking)
  - Asset Actions (to record freeze start/end)
  - Subscriptions (with correct dates)
  - Billing Schedule adjustments

---

## Technical Notes

### Files Modified
- `force-app/main/default/classes/FreezeAmendmentQuoteService.cls`
- `force-app/main/default/classes/FreezeRequestWizardController.cls`
- `force-app/main/default/classes/RepriceQuotesPST.cls`
- `force-app/main/default/lwc/freezeRequestWizard/`
- `force-app/main/default/permissionsets/Freeze_Management_User.permissionset-meta.xml`

### Key Objects
- **FreezeRequest__c** - Custom object tracking freeze requests
- **Quote** - Standard object for amendments
- **QuoteAction** - Links Quote to Asset for amendments
- **QuoteLineItem** - Quantity changes for freeze start/end
- **Asset** - Membership records
- **Subscription** (NOT YET IMPLEMENTED) - Required for proration

### API Integration
- **PlaceSalesTransaction (RevSalesTrxn)** - Used for Quote repricing
- Runs asynchronously via `@future` method due to user context restrictions
- Named Credential: `Salesforce_Same_Org` (must be authenticated)

### Test Scripts
- `scripts/simple-freeze-test.apex` - Direct FreezeRequest creation test
- `scripts/test-lwc-call-exactly.apex` - Tests LWC → Apex call pattern

---

## Next Steps (Prioritized)

1. **Research RCA Subscription Patterns**
   - Review Salesforce documentation on RCA subscription amendments
   - Determine how to integrate freeze logic with Subscriptions
   - Test subscription creation from Quote conversion

2. **Implement Subscription Logic**
   - Modify FreezeAmendmentQuoteService to create/update Subscriptions
   - Ensure start/end dates flow correctly to Subscription records
   - Test proration calculations

3. **Configure Tax Settings**
   - Identify products used in freeze workflows
   - Disable tax on freeze-related products/line items
   - Test Quote creation with tax = 0

4. **Build Quote → Order Conversion**
   - Decide on automatic vs. manual approval workflow
   - Implement conversion logic (Flow or Apex)
   - Verify Asset State Periods are created correctly

5. **End-to-End Testing**
   - Create freeze request via LWC
   - Verify Quote creation with all fields
   - Convert Quote to Order
   - Verify Subscription creation with correct dates
   - Verify proration calculation
   - Test freeze activation (at start date)
   - Test freeze end (at end date)
   - Verify billing resumes correctly

6. **Production Checklist**
   - Document user guide for freeze request process
   - Create admin guide for approval workflow (if manual)
   - Set up monitoring for failed Quote/Order conversions
   - Configure scheduled jobs if needed for freeze activation
   - Load test with multiple concurrent freeze requests

---

## Notes

**Excellent progress made:**
- UI is clean and functional
- Backend service is solid and well-structured
- Quote creation includes all necessary fields
- Automatic repricing works
- Permission sets configured

**What's missing is primarily configuration and Subscription integration, not architectural issues.**

The foundation is strong - the remaining work is to bridge from Quote → Order → Subscription with proper proration and tax handling.

---

**Created:** 2026-03-15
**Status:** In Progress
**Next Review:** After Subscription research phase
