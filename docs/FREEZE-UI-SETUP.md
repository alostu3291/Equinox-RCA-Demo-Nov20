# Freeze Request Wizard - UI Setup Guide

## ✅ What's Deployed

- **LWC Component**: `freezeRequestWizard` - Interactive wizard for creating freeze requests
- **Apex Controller**: `FreezeRequestWizardController` - Backend logic
- **Freeze Amendment Service**: `FreezeAmendmentQuoteService` - Creates amendment Quotes
- **Auto Repricing**: `RepriceQuotesPST` - Automatically reprices Quotes

## 🎯 How to Add the Button to Account Page

### Option 1: Quick Action (Recommended)

1. **Create Quick Action**:
   - Setup → Object Manager → Account
   - Buttons, Links, and Actions → New Action
   - **Action Type**: Lightning Component
   - **Lightning Component**: `c:freezeRequestWizard`
   - **Label**: `Request Membership Freeze`
   - **Name**: `Request_Membership_Freeze`
   - **Icon**: Choose `custom:custom63` or any freeze-related icon
   - Save

2. **Add to Page Layout**:
   - Setup → Object Manager → Account → Page Layouts
   - Select your Account page layout
   - Click "Layout Properties" or "Mobile & Lightning Actions"
   - Drag `Request Membership Freeze` to the Salesforce Mobile and Lightning Experience Actions section
   - Save

3. **Test It**:
   - Go to any Account record
   - Click the dropdown arrow (▼) in the top right
   - Click "Request Membership Freeze"

### Option 2: Add to Record Page

1. **Edit Account Record Page**:
   - Go to any Account record
   - Click ⚙️ (Setup) → Edit Page

2. **Add Component**:
   - Drag `freezeRequestWizard` component from left panel onto the page
   - Place it in a prominent location (recommendation: top of right sidebar)
   - Save and Activate

## 🎬 How to Use in the UI

### Step-by-Step User Flow:

1. **Open Account Record**
   - Navigate to an Account with memberships (Assets)

2. **Click "Request Membership Freeze"**
   - From the actions dropdown (⋮ or ▼)
   - OR from the record page (if added to page layout)

3. **Wizard Opens - Shows:**
   - All active memberships (Assets) for the account
   - Checkboxes to select which memberships to freeze

4. **Select Memberships**
   - Check one or more memberships
   - Example: "Equinox Membership", "Personal Training", etc.

5. **Set Freeze Dates**
   - **Start Date**: When freeze begins (defaults to 7 days from today)
   - **End Date**: When freeze ends (defaults to 30 days after start)
   - See duration automatically calculated

6. **Provide Reason**
   - **Category**: Personal, Medical, Travel, Financial, Other
   - **Notes**: Optional additional details

7. **Review Summary**
   - Shows: # of memberships, dates, duration, reason
   - Note: "Amendment Quotes will be automatically created and repriced"

8. **Click "Create Freeze Request"**
   - ✅ FreezeRequest records created
   - ✅ Amendment Quotes created (one per membership)
   - ✅ QuoteActions linked to Assets
   - ✅ QuoteLineItems created (freeze start + freeze end)
   - ✅ **Quotes automatically repriced**
   - ✅ Success message displayed

9. **What Happens Next:**
   - Quote(s) are ready in "Draft" status
   - Navigate to Quotes to review pricing
   - Convert Quote to Order when ready
   - Order creates Asset State Periods
   - Asset shows frozen status during freeze period

## 📋 What the Wizard Does Automatically

```
User clicks button
  ↓
Wizard shows memberships
  ↓
User selects & submits
  ↓
FreezeRequest__c created (Status = Approved)
  ↓
FreezeAmendmentQuoteService.createFreezeAmendmentQuote() called
  ↓
Creates:
  - Quote (with freeze dates)
  - 2 QuoteActions (freeze start + end)
  - 2 QuoteLineItems (quantity changes)
  ↓
RepriceQuotesPST.repriceQuotesPST() called automatically
  ↓
Quote pricing recalculated ✅
  ↓
Success! Quote ready for conversion
```

## 🎨 UI Features

### What Users See:
- **Clean wizard interface**
- **Checkbox selection** for multiple memberships
- **Date pickers** with smart defaults
- **Duration calculator** (shows "30 days" automatically)
- **Reason dropdown** with common categories
- **Summary box** before submission
- **Success/error messages**
- **Loading spinners** during processing

### Data Shown for Each Membership:
- Product Name
- Status
- Asset ID

## 🔧 Customization Options

### Change Default Freeze Duration:
Edit `freezeRequestWizard.js` line 30:
```javascript
end.setDate(end.getDate() + 30); // Change 30 to your default days
```

### Add More Reason Categories:
Edit `freezeRequestWizard.js` line 23:
```javascript
reasonOptions = [
    { label: 'Personal', value: 'Personal' },
    { label: 'Medical', value: 'Medical' },
    // Add more here
];
```

### Change Auto-Approval:
Edit `FreezeRequestWizardController.cls` line 50:
```apex
Status__c = 'Approved', // Change to 'Pending' if manual approval needed
```

## 🧪 Testing Checklist

- [ ] Quick Action appears on Account page
- [ ] Clicking action opens wizard
- [ ] Memberships (Assets) load correctly
- [ ] Can select multiple memberships
- [ ] Dates default correctly (7 days, 30 days)
- [ ] Duration calculates correctly
- [ ] Reason dropdown works
- [ ] Summary displays correct info
- [ ] Submit button creates FreezeRequests
- [ ] Amendment Quotes are created automatically
- [ ] Quotes are repriced automatically
- [ ] Success message appears
- [ ] Page refreshes/closes after success

## 📊 Where to Find Created Records

After using the wizard:

1. **FreezeRequest__c**:
   - Related to Asset
   - Related to Account
   - Status = "Approved"
   - Amendment_ID__c = Quote ID

2. **Quote**:
   - Name: "Freeze Amendment - [FreezeRequest Name]"
   - Status: Draft
   - StartDate: Freeze start date
   - Total Price: Calculated (after repricing)

3. **QuoteActions** (2 per freeze):
   - Type: Amend
   - SourceAssetId: Original Asset
   - One for freeze start, one for freeze end

4. **QuoteLineItems** (2 per freeze):
   - Freeze START: Quantity = -1 (reduce to 0)
   - Freeze END: Quantity = +1 (restore to 1)

## ⚡ Next Steps After Freeze Created

1. Review Quote(s) in Salesforce
2. Verify pricing is correct (after automatic repricing)
3. Convert Quote to Order (manual or automated)
4. Order creates Asset State Periods
5. Asset billing pauses during freeze period
6. Asset billing resumes after freeze end date

## 🎉 Complete Flow Summary

```
User Experience:
  Account Page → Click Button → Select Memberships → Set Dates → Submit
                                                                    ↓
Technical Flow:                                                     ↓
  FreezeRequest Created → Quote Created → Repriced → Ready for Order
                              ↓
                    (2 QuoteActions + 2 QuoteLineItems)
```

All automated! No manual steps needed after clicking submit. 🚀
