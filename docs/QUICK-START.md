# Quick Start - Add Products to Order from UI

## ✅ What's Deployed

1. **Apex Method** - `PlaceSalesTransactionFlowAction.addProductsToOrder()`
2. **Example LWC** - `addProductsToOrder` component
3. **Test Scripts** - Verified and working

---

## 🚀 How to Use (3 Steps)

### Step 1: Get PricebookEntry IDs from User Selection

```javascript
// In your product selector component
const selectedIds = ['01uXXXXXXXXXXXX', '01uYYYYYYYYYYYY'];
```

### Step 2: Call Apex Method

```javascript
import addProductsToOrder from '@salesforce/apex/PlaceSalesTransactionFlowAction.addProductsToOrder';

addProductsToOrder({
    orderId: this.recordId,
    pricebookEntryIds: selectedIds
})
.then(result => {
    if (result.success) {
        // Success! Products added with quantity = 1
    } else {
        // Show error: result.errorMessage
    }
});
```

### Step 3: Products Added! ✅

All products are automatically:
- Added with **quantity = 1**
- Set with proper **BillingFrequency2** (Monthly/Annual)
- Set with **PeriodBoundary** (Anniversary)
- Based on **ProductSellingModel** type

---

## 📝 Example Response

```javascript
{
    success: true,
    orderId: "801XXXXXXXXXXX",
    errorMessage: null
}
```

---

## 🧪 Test It

```bash
sf apex run -f scripts/TestLWCMethod.apex -o Equinox
```

**Expected:**
```
✅ SUCCESS!
📦 OrderItems created: 2
   Quantity: 1.00 (always 1)
   BillingFrequency2: Monthly
   PeriodBoundary: Anniversary
```

---

## 📚 Full Documentation

- **Integration Guide**: `docs/UI-INTEGRATION-GUIDE.md`
- **API Details**: `docs/DEPLOYMENT-SUCCESS.md`
- **Example LWC**: `force-app/main/default/lwc/addProductsToOrder/`

---

## ✨ Key Features

- ✅ No Flow limitations
- ✅ Quantity always = 1 (automatic)
- ✅ Subscription fields set automatically
- ✅ Works from any UI (LWC, Aura, VF)
- ✅ Proper error handling
- ✅ Type-safe and performant
