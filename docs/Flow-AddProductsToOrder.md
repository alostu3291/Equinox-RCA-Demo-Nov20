# Flow: Add Products to Order via PlaceTransaction

## Overview

This flow adds products to an existing Order using the RCA PlaceTransaction API. The flow calls an Invocable Apex method which handles the API call.

## Architecture

```
┌─────────────┐      ┌─────────────┐      ┌──────────────────────────┐      ┌────────────────┐
│   Account   │      │    Order    │      │   Flow: Add Products     │      │ PlaceTransaction│
│  (via DML)  │─────>│  (via DML)  │─────>│  Calls Invocable Apex    │─────>│      API        │
└─────────────┘      └─────────────┘      └──────────────────────────┘      └────────────────┘
                                                        │
                                                        v
                                           RCAPlaceTransactionInvocable
                                                        │
                                                        v
                                            RCAPlaceTransactionService
                                                        │
                                                        v
                                              HTTP Callout to API
```

## Building the Flow

### Prerequisites
1. Deploy `RCAPlaceTransactionInvocable.cls`
2. Ensure Named Credential `Salesforce_Same_Org` is authenticated

### Flow Configuration

**Flow Type:** Record-Triggered Flow (After Save) OR Autolaunched Flow

**Object:** Order

**Trigger:** After a record is updated

#### Flow Elements:

---

### 1. Start Element
- **Object:** Order
- **Trigger:** After a record is updated
- **Entry Conditions:** `Status = 'Draft'` (or your custom condition)

---

### 2. Get Records - Get Products to Add
- **Label:** Get Products to Add
- **Object:** PricebookEntry
- **Conditions:**
  - `Pricebook2Id = {!$Record.Pricebook2Id}`
  - `IsActive = true`
  - `ProductSellingModelId != null`
- **Store Output:** `{!varProductsToAdd}` (Record Collection)

---

### 3. Loop - Process Each Product
- **Label:** Loop Through Products
- **Collection:** `{!varProductsToAdd}`
- **Current Item:** `{!varCurrentProduct}`

---

### 4. Assignment - Build Order Line
Inside the loop, create an OrderLineInput record:

- **Label:** Build Order Line
- **Variable:** `{!varOrderLineInput}` (Apex-Defined Type: `RCAPlaceTransactionInvocable.OrderLineInput`)
- **Assignments:**
  - `productId = {!varCurrentProduct.Product2Id}`
  - `pricebookEntryId = {!varCurrentProduct.Id}`
  - `quantity = 1`
  - `unitPrice = {!varCurrentProduct.UnitPrice}`
  - `listPrice = {!varCurrentProduct.UnitPrice}`
  - `serviceDate = {!$Flow.CurrentDate}`

---

### 5. Assignment - Add to Collection
- **Label:** Add to Order Lines Collection
- **Variable:** `{!varOrderLines}` (Record Collection of `OrderLineInput`)
- **Assignment:** Add `{!varOrderLineInput}` to `{!varOrderLines}`

---

### 6. Action - Call PlaceTransaction
After the loop:

- **Label:** Add Products to Order (PlaceTransaction)
- **Action Type:** Apex Action
- **Apex Class:** RCAPlaceTransactionInvocable
- **Action:** addProductsToOrder
- **Input Variables:**
  - `orderId = {!$Record.Id}`
  - `orderLines = {!varOrderLines}`
- **Store Output:** `{!varPlaceTransactionResult}`

---

### 7. Decision - Check Success
- **Label:** Check if Successful
- **Outcome: Success:**
  - `{!varPlaceTransactionResult.success} = true`
- **Outcome: Failed:**
  - Default

---

### 8a. Screen/Email - Success
- Show success message or log

---

### 8b. Screen/Email - Failed
- Show error: `{!varPlaceTransactionResult.errorMessage}`

---

## Flow Variables

| Variable Name | Data Type | Description |
|---------------|-----------|-------------|
| `varProductsToAdd` | Record Collection (PricebookEntry) | Products to add to Order |
| `varCurrentProduct` | Record (PricebookEntry) | Current product in loop |
| `varOrderLineInput` | Apex-Defined (`RCAPlaceTransactionInvocable.OrderLineInput`) | Single order line |
| `varOrderLines` | Apex-Defined Collection | All order lines to add |
| `varPlaceTransactionResult` | Apex-Defined (`RCAPlaceTransactionInvocable.PlaceTransactionResult`) | API result |

---

## Alternative: Autolaunched Flow (Called from Apex/Process)

If you want to call this Flow from Apex or another process:

**Flow Type:** Autolaunched Flow

**Input Variables:**
- `recordId` (Text) - Order ID

**Get Record Element:**
- Get Order record using `{!recordId}`
- Then follow steps 2-8 above

**Call from Apex:**
```apex
Map<String, Object> params = new Map<String, Object>{
    'recordId' => orderId
};

Flow.Interview.Add_Products_To_Order flow = new Flow.Interview.Add_Products_To_Order(params);
flow.start();
```

---

## Testing

### Test Script (No Flow Required)
The invocable method can be tested directly:

```bash
sf apex run -f scripts/TestFullWorkflow_AccountOrderFlow.apex -o Equinox
```

This script:
1. Creates Account via DML
2. Creates Order via DML
3. Calls the invocable method directly (simulates Flow)
4. Verifies OrderItems, OrderAction, AppUsageAssignment

### Test with Flow
1. Create the Flow as described above
2. Create an Account manually
3. Create an Order manually with Status = 'Draft'
4. Update the Order (triggers the Flow)
5. Verify OrderItems are created with correct subscription fields

---

## Key Success Fields

The invocable method ensures these fields are set correctly based on ProductSellingModel:

### Evergreen Products (Monthly/Annual)
- ✅ `ServiceDate` = Start date
- ✅ `BillingFrequency2` = 'Monthly' or 'Annual'
- ✅ `PeriodBoundary` = 'Anniversary'

### One-Time Products
- ✅ `ServiceDate` = Order date
- ❌ No `BillingFrequency2` or `PeriodBoundary`

---

## Troubleshooting

### Error: "Session expired or invalid"
- Authenticate the Named Credential: Setup → Named Credentials → Salesforce_Same_Org → Authenticate

### Error: "You have uncommitted work pending"
- Ensure Flow calls Action AFTER all DML operations complete
- Use "After Save" trigger, not "Before Save"

### Products not being added
- Check `ProductSellingModelId` is not null on PricebookEntry
- Verify PricebookEntry matches Order's Pricebook2Id
- Check Flow debug logs for errors

---

## Next Steps

1. Deploy `RCAPlaceTransactionInvocable.cls`
2. Build Flow in Setup → Flows
3. Test with sample Order
4. Verify Assets/Subscriptions created after Order activation
