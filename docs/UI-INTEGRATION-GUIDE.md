# UI Integration Guide - Add Products to Order

## Overview

The `PlaceSalesTransactionFlowAction.addProductsToOrder()` Apex method allows you to add selected products to an Order from any UI component. All products are added with **quantity = 1** and proper subscription fields (BillingFrequency2, PeriodBoundary) based on ProductSellingModel.

---

## What's Been Deployed ✅

### 1. Apex Method (Updated)
**File**: `PlaceSalesTransactionFlowAction.cls`

**New Method:**
```apex
@AuraEnabled
public static Result addProductsToOrder(String orderId, List<String> pricebookEntryIds)
```

**Parameters:**
- `orderId` - The Order ID to add products to
- `pricebookEntryIds` - List of PricebookEntry IDs selected by user

**Returns:**
- `Result.success` (Boolean) - True if successful
- `Result.orderId` (String) - The Order ID
- `Result.errorMessage` (String) - Error message if failed

**Features:**
- ✅ Automatically sets quantity = 1 for all products
- ✅ Queries ProductSellingModel and sets subscription fields
- ✅ Sets BillingFrequency2 (Monthly/Annual) for Evergreen products
- ✅ Sets PeriodBoundary = Anniversary for subscriptions
- ✅ Uses CommerceOrders.PlaceOrderExecutor API (proven to work)

### 2. Example LWC Component ✅
**Path**: `force-app/main/default/lwc/addProductsToOrder/`

A starter LWC component that can be:
- Placed on Order record pages
- Customized with your product selector
- Integrated with your existing UI components

---

## How to Use

### Option 1: Lightning Web Component (LWC)

#### Basic Example:

```javascript
import { LightningElement, api } from 'lwc';
import addProductsToOrder from '@salesforce/apex/PlaceSalesTransactionFlowAction.addProductsToOrder';

export default class MyProductSelector extends LightningElement {
    @api recordId; // Order ID

    handleAddProducts() {
        // Get selected PricebookEntry IDs from your UI
        const selectedIds = ['01uXXXXXXXXXXXX', '01uYYYYYYYYYYYY'];

        addProductsToOrder({
            orderId: this.recordId,
            pricebookEntryIds: selectedIds
        })
        .then(result => {
            if (result.success) {
                // Success! Products added with quantity = 1
                console.log('Products added to Order:', result.orderId);
            } else {
                console.error('Error:', result.errorMessage);
            }
        })
        .catch(error => {
            console.error('Error:', error);
        });
    }
}
```

#### Integration with Product Selector:

```javascript
// In your product selector component
handleProductSelected(event) {
    const selectedPricebookEntryIds = event.detail.selectedIds;

    addProductsToOrder({
        orderId: this.recordId,
        pricebookEntryIds: selectedPricebookEntryIds
    })
    .then(result => {
        if (result.success) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: `${selectedPricebookEntryIds.length} product(s) added to Order`,
                    variant: 'success'
                })
            );
            // Refresh the page or related lists
            this.refreshOrderItems();
        } else {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: result.errorMessage,
                    variant: 'error'
                })
            );
        }
    });
}
```

---

### Option 2: Aura Component

```javascript
// Controller.js
({
    handleAddProducts: function(component, event, helper) {
        const orderId = component.get('v.recordId');
        const selectedIds = component.get('v.selectedPricebookEntryIds');

        const action = component.get('c.addProductsToOrder');
        action.setParams({
            orderId: orderId,
            pricebookEntryIds: selectedIds
        });

        action.setCallback(this, function(response) {
            const state = response.getState();
            if (state === 'SUCCESS') {
                const result = response.getReturnValue();
                if (result.success) {
                    // Success - products added with quantity = 1
                    helper.showToast('Success', 'Products added!', 'success');
                } else {
                    helper.showToast('Error', result.errorMessage, 'error');
                }
            }
        });

        $A.enqueueAction(action);
    }
})
```

---

### Option 3: Visualforce + JavaScript Remoting

```javascript
// Visualforce page
<apex:page standardController="Order">
    <script>
        function addProducts() {
            var orderId = '{!Order.Id}';
            var pricebookEntryIds = ['01uXXXXXXX', '01uYYYYYYY'];

            PlaceSalesTransactionFlowAction.addProductsToOrder(
                orderId,
                pricebookEntryIds,
                function(result, event) {
                    if (event.status && result.success) {
                        alert('Products added successfully!');
                    } else {
                        alert('Error: ' + result.errorMessage);
                    }
                }
            );
        }
    </script>
    <button onclick="addProducts()">Add Products</button>
</apex:page>
```

---

### Option 4: Direct Apex Call (for Triggers/Batch/etc)

```apex
// Call from Apex
List<String> pricebookEntryIds = new List<String>{
    '01uKZ000000mNUHYA2',
    '01uKZ000000mNUMYA2'
};

PlaceSalesTransactionFlowAction.Result result =
    PlaceSalesTransactionFlowAction.addProductsToOrder(
        orderId,
        pricebookEntryIds
    );

if (result.success) {
    System.debug('✅ Products added to Order: ' + result.orderId);
} else {
    System.debug('❌ Error: ' + result.errorMessage);
}
```

---

## Example LWC Component (Deployed)

The example component in `lwc/addProductsToOrder/` includes:

### JavaScript (`addProductsToOrder.js`)
- `@api recordId` - Gets Order ID from record page
- `handleProductSelection()` - Event handler for product selection
- `handleAddProducts()` - Calls Apex to add products
- Error handling and success notifications
- Loading state management

### HTML (`addProductsToOrder.html`)
- Card layout with instructions
- Product selection area (integrate your selector here)
- Add Products button
- Loading spinner

### Meta XML (`addProductsToOrder.js-meta.xml`)
- Available on Order record pages
- Can be added via Lightning App Builder

---

## How to Add to Order Page

1. **Navigate to Order record page**
2. **Click Setup (gear icon) → Edit Page**
3. **Drag "Add Products to Order" component onto page**
4. **Save and Activate**

---

## Customization Guide

### Integrate Your Product Selector

Replace the TODO comment in the HTML with your product selector:

```html
<!-- In addProductsToOrder.html -->
<c-your-product-selector
    record-id={recordId}
    onproductselect={handleProductSelection}>
</c-your-product-selector>
```

Your product selector should fire an event with this structure:

```javascript
// In your product selector component
this.dispatchEvent(new CustomEvent('productselect', {
    detail: {
        selectedIds: ['01uXXXXXXXX', '01uYYYYYYYY'] // PricebookEntry IDs
    }
}));
```

---

## What Happens Behind the Scenes

```
User selects products in UI
         │
         ▼
UI captures PricebookEntry IDs
         │
         ▼
Call addProductsToOrder(orderId, pricebookEntryIds)
         │
         ├─> Query PricebookEntries
         ├─> Build OrderItems (Quantity = 1 for all)
         ├─> Query ProductSellingModel
         ├─> Set subscription fields
         │
         ▼
Call CommerceOrders.PlaceOrderExecutor
         │
         ├─> Create OrderAction (Type='Add')
         ├─> Create OrderItems with proper fields
         ├─> BillingFrequency2 = Monthly/Annual
         ├─> PeriodBoundary = Anniversary
         │
         ▼
✅ Success! Products added to Order
```

---

## Testing

### Test Script
Run: `sf apex run -f scripts/TestLWCMethod.apex -o Equinox`

**Expected Output:**
```
✅ SUCCESS!
📦 OrderItems created: 2
   - Equinox Membership
     Quantity: 1.00 (always 1)
     BillingFrequency2: Monthly
     PeriodBoundary: Anniversary
```

---

## Error Handling

The method returns a `Result` object with error details:

```javascript
.then(result => {
    if (result.success) {
        // Success path
    } else {
        // Error path - show result.errorMessage to user
        console.error('Error:', result.errorMessage);
    }
})
.catch(error => {
    // Network or unexpected error
    console.error('Unexpected error:', error);
});
```

**Common Errors:**
- `List has no rows for assignment to SObject` - Invalid PricebookEntry ID or Order ID
- `Attempt to de-reference a null object` - Missing required data
- `FIELD_CUSTOM_VALIDATION_EXCEPTION` - Order validation rules failed

---

## API Limits

- **Max PricebookEntries per call**: No hard limit, but keep reasonable (< 200 for performance)
- **Governor Limits**: Standard Apex limits apply
  - SOQL queries: 100 per transaction
  - DML statements: 150 per transaction
  - Callouts: 100 per transaction

**Best Practice:** For bulk operations (> 50 products), consider batching:

```javascript
// Split large arrays into chunks
const chunkSize = 50;
for (let i = 0; i < selectedIds.length; i += chunkSize) {
    const chunk = selectedIds.slice(i, i + chunkSize);
    await addProductsToOrder({ orderId, pricebookEntryIds: chunk });
}
```

---

## Advantages of This Approach

✅ **No Flow limitations** - Direct Apex call, no collection filtering issues
✅ **Always quantity = 1** - Automatic, no user input needed
✅ **Subscription fields set automatically** - Based on ProductSellingModel
✅ **Type-safe** - Strong typing in JavaScript/Apex
✅ **Error handling** - Detailed error messages returned
✅ **Performance** - Single Apex call, optimized queries
✅ **Flexible** - Can be called from any UI framework

---

## Next Steps

1. **Add your product selector component** to the LWC
2. **Deploy to Order record page** via Lightning App Builder
3. **Test with real users** in sandbox
4. **Deploy to production** after UAT

---

## Files

| File | Purpose | Status |
|------|---------|--------|
| `PlaceSalesTransactionFlowAction.cls` | Apex with @AuraEnabled method | ✅ Deployed |
| `lwc/addProductsToOrder/` | Example LWC component | ✅ Deployed |
| `scripts/TestLWCMethod.apex` | Test script | ✅ Created |
| `docs/UI-INTEGRATION-GUIDE.md` | This guide | ✅ Created |

---

## Support

For issues or questions:
- Check debug logs for detailed error messages
- Test with `scripts/TestLWCMethod.apex` to isolate issues
- Review `docs/DEPLOYMENT-SUCCESS.md` for API details
