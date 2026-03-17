# How to Test the LWC Component (User-Ready)

## ✅ Component is NOW Ready to Test!

The `addProductsToOrder` LWC component is **fully functional** with a built-in product selector. Users can test it immediately!

---

## Step 1: Add Component to Order Page (5 minutes)

### Option A: Lightning App Builder (Recommended)

1. **Navigate to any Order record** in your org
2. **Click the Setup gear icon** (⚙️) in the top-right → **Edit Page**
3. **Drag the "Add Products to Order" component** from the left sidebar onto the page
   - Find it under "Custom" or search for "Add Products"
4. **Save** the page
5. **Click "Activation"** → Assign to org default or specific profiles
6. **Click "Back"** to return to the Order

---

## Step 2: Test the Component

### What You'll See:

**Card Title:** "Add Products to Order"

**Instructions:** "Select products from the Order's pricebook to add. All products will be added with quantity = 1 and proper subscription fields."

**Product List:**
- Checkboxes for each available product
- Shows: Product Name - $Price
- Example: "Equinox Membership - $99.00"

**Selection Counter:**
- Shows: "X product(s) selected (will be added with quantity = 1)"

**Add Button:**
- Label changes: "Add 3 Product(s) (Qty = 1)"

---

## Step 3: Test Adding Products

1. **Check 1-3 products** from the list
2. **Click "Add X Product(s)"** button
3. **Wait for success message** (green toast notification)
4. **Scroll down to Order Products** related list
5. **Verify:**
   - ✅ Products added
   - ✅ Quantity = 1 for each
   - ✅ BillingFrequency2 set (for Evergreen products)
   - ✅ PeriodBoundary set (for Evergreen products)

---

## What Happens Behind the Scenes

```
User checks products
         ↓
Clicks "Add Products"
         ↓
Component calls Apex with PricebookEntry IDs
         ↓
Apex creates OrderItems (Qty = 1)
         ↓
Apex queries ProductSellingModel
         ↓
Sets BillingFrequency2/PeriodBoundary
         ↓
Calls CommerceOrders.PlaceOrderExecutor
         ↓
✅ Products added to Order!
```

---

## Expected Results

### For Evergreen Products:
```
Product: Equinox Membership
Quantity: 1
BillingFrequency2: Monthly
PeriodBoundary: Anniversary
ServiceDate: Today's date
```

### For One-Time Products:
```
Product: Initiation Fee
Quantity: 1
BillingFrequency2: (blank)
PeriodBoundary: (blank)
ServiceDate: Today's date
```

---

## Troubleshooting

### "No products available"
**Cause:** Order's pricebook has no active products with ProductSellingModel
**Fix:** Add products to the pricebook and ensure ProductSellingModel is set

### Component not visible
**Cause:** Not added to page layout or not activated
**Fix:** Follow Step 1 again, ensure you clicked "Activation"

### "Failed to load products"
**Cause:** Order might not have a Pricebook assigned
**Fix:** Ensure Order.Pricebook2Id is set

### Products don't show checkboxes
**Cause:** Browser compatibility or cache issue
**Fix:** Hard refresh (Ctrl+Shift+R / Cmd+Shift+R) or try different browser

---

## Demo Video Script (for training users)

1. "I'm on an Order record for ABC Company"
2. "I want to add some products to this Order"
3. "I see the 'Add Products to Order' component"
4. "It shows all available products from our pricebook"
5. "I'll select Membership, Family Add-on, and Digital Access"
6. "Notice it says '3 products selected' and they'll all be added with quantity = 1"
7. "I click 'Add 3 Products'"
8. "Success! The products are now on the Order"
9. "If I look at the Order Items, each has quantity = 1"
10. "And notice the subscription fields are set automatically based on the product type"

---

## Quick Reference

| What | Where | Result |
|------|-------|--------|
| Component Name | "Add Products to Order" | Shows in App Builder |
| Location | Order Record Page | Via Lightning App Builder |
| Products Shown | From Order's Pricebook2Id | Only active with ProductSellingModel |
| Quantity | Always 1 | Cannot be changed (by design) |
| Subscription Fields | Auto-set | Based on ProductSellingModel |

---

## Testing Checklist

- [ ] Component appears on Order page
- [ ] Products list loads (shows X products)
- [ ] Can select multiple products via checkboxes
- [ ] Selection count updates as I check boxes
- [ ] Button label updates ("Add 3 Product(s)")
- [ ] Clicking Add shows loading spinner
- [ ] Success toast appears
- [ ] Checkboxes clear after success
- [ ] Order Products related list updates
- [ ] Each product has Quantity = 1
- [ ] Evergreen products have BillingFrequency2 set
- [ ] Evergreen products have PeriodBoundary set

---

## Next Steps After Testing

1. ✅ **Confirm it works** - Test with real products
2. 🎨 **Customize styling** - Adjust colors/layout to match branding
3. 📱 **Test on mobile** - Verify works on Salesforce Mobile
4. 👥 **Train users** - Show them how to use it
5. 🚀 **Deploy to production** - After UAT approval

---

## Support

- **Test Script**: Run `sf apex run -f scripts/TestLWCMethod.apex -o Equinox`
- **Product List Test**: Run `sf apex run -f scripts/TestProductList.apex -o Equinox`
- **Full Documentation**: See `docs/UI-INTEGRATION-GUIDE.md`

---

## Summary

✅ **Component is deployed and functional**
✅ **Built-in product selector (checkboxes)**
✅ **All products added with quantity = 1**
✅ **Subscription fields set automatically**
✅ **Ready for user testing right now!**

**Just add it to an Order page and start testing!** 🚀
