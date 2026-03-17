# PlaceOrder API vs PlaceTransaction API

## Overview

Both APIs are part of Salesforce RCA (Revenue Cloud Advanced) and allow creating Orders with proper subscription fields for RLM assetization. The key difference is **when** you use them in your workflow.

## PlaceOrder API

**Use Case:** Create a **new Order** + products in one transaction

**Endpoint:** `/services/data/v66.0/commerce/sales-orders/actions/place`

**Class:** `RCAPlaceOrderService.cls`

**Graph Structure:**
1. Order (creates new Order)
2. OrderAction (Type='Add')
3. AppUsageAssignment (RevenueLifecycleManagement)
4. OrderItems (1+)

**Example:**
```apex
List<RCAPlaceOrderService.OrderItemRequest> items = new List<RCAPlaceOrderService.OrderItemRequest>();

items.add(new RCAPlaceOrderService.OrderItemRequest{
    productId = membershipProductId,
    pricebookEntryId = pbeId,
    quantity = 1,
    unitPrice = 199.00,
    listPrice = 199.00,
    serviceDate = Date.today()
});

RCAPlaceOrderService.PlaceOrderResult result = RCAPlaceOrderService.placeOrderSync(
    accountId,
    contactId,
    pricebookId,
    items,
    Date.today()
);
```

---

## PlaceTransaction API

**Use Case:** Add products to an **existing Order** (created via DML)

**Endpoint:** `/services/data/v66.0/commerce/sales-orders/actions/place-transaction`

**Class:** `RCAPlaceTransactionService.cls`

**Graph Structure:**
1. OrderAction (Type='Add', references existing Order)
2. AppUsageAssignment (only if Order doesn't have one)
3. OrderItems (1+)

**Example:**
```apex
// Step 1: Create Order via DML
Order newOrder = new Order(
    AccountId = accountId,
    EffectiveDate = Date.today(),
    Pricebook2Id = pricebookId,
    Status = 'Draft',
    Type = 'New'
);
insert newOrder;

// Step 2: Add products using PlaceTransaction
List<RCAPlaceTransactionService.OrderItemRequest> items = new List<RCAPlaceTransactionService.OrderItemRequest>();

items.add(new RCAPlaceTransactionService.OrderItemRequest{
    productId = membershipProductId,
    pricebookEntryId = pbeId,
    quantity = 1,
    unitPrice = 199.00,
    listPrice = 199.00,
    serviceDate = Date.today()
});

RCAPlaceTransactionService.PlaceTransactionResult result =
    RCAPlaceTransactionService.placeTransactionSync(newOrder.Id, items);
```

---

## Key Differences

| Aspect | PlaceOrder | PlaceTransaction |
|--------|------------|------------------|
| **Order Creation** | ✅ Creates new Order | ❌ Uses existing Order |
| **OrderAction** | References `@{refOrder.id}` | References real Order ID |
| **AppUsageAssignment** | Always creates | Only if missing |
| **Scenario** | One-shot order creation | Incremental product additions |
| **Graph References** | Uses `@{refOrder.id}` | Uses real IDs |

---

## ProductSellingModel Logic

Both APIs check the **ProductSellingModel** on each product to determine which fields to set:

### Evergreen Monthly Products
```apex
if (psmName == 'Evergreen Monthly' || pricingTermUnit == 'Month') {
    itemRecord.put('ServiceDate', item.serviceDate.format());
    itemRecord.put('PeriodBoundary', 'Anniversary');
    itemRecord.put('BillingFrequency2', 'Monthly');
}
```

**Examples:**
- Membership products (All-Access, Peak, etc.)
- Add-on products (Family, Digital)

### One-Time Products
```apex
else if (psmName == 'One-Time') {
    if (item.serviceDate != null) {
        itemRecord.put('ServiceDate', item.serviceDate.format());
    }
    // No BillingFrequency2 or PeriodBoundary
}
```

**Examples:**
- Initiation fees
- Personal Training packages

---

## Testing

### Test PlaceOrder API:
```bash
sf apex run -f scripts/TestPlaceOrderAPI.apex -o Equinox
```

### Test PlaceTransaction API:
```bash
sf apex run -f scripts/TestPlaceTransactionAPI.apex -o Equinox
```

---

## When to Use Which

### Use PlaceOrder When:
- Creating a new membership order from scratch
- Building a checkout flow that creates Order + products in one step
- You don't need to manipulate the Order record before adding products

### Use PlaceTransaction When:
- Order already exists (created via DML or UI)
- Adding products to an order incrementally
- You need to set custom fields on Order before adding products
- Building a "cart" experience where Order exists first

---

## Critical Success Factors

### 1. AppUsageAssignment
**MUST** exist on Order for RCA assetization:
```apex
AppUsageAssignmentaua = new AppUsageAssignment(
    RecordId = orderId,
    AppUsageType = 'RevenueLifecycleManagement'
);
```

### 2. Subscription Fields
For Evergreen products, **MUST** set:
- `BillingFrequency2 = 'Monthly'`
- `PeriodBoundary = 'Anniversary'`
- `ServiceDate = Date.today()`

### 3. Named Credential
Both APIs require Named Credential for same-org callouts:
- **Name:** `Salesforce_Same_Org`
- **URL:** Your org's My Domain URL
- **Identity Type:** Named Principal
- **Authentication:** OAuth 2.0

---

## Troubleshooting

### Error: "Order must have AppUsageAssignment"
- Ensure AppUsageAssignment is created in the graph
- For PlaceTransaction, check if Order already has one

### Error: "ServiceDate is required"
- Set `serviceDate` on OrderItemRequest for Evergreen products

### Error: "BillingFrequency2 is invalid"
- Only set for Evergreen products (check ProductSellingModel)
- Don't set for One-Time products

### Error: "Invalid cross-reference key"
- PlaceOrder: Use `@{refOrder.id}` for graph references
- PlaceTransaction: Use real Order ID (not graph reference)

---

## Architecture Decision

**Equinox Implementation Strategy:**

1. **MembershipOrderService** creates Order via DML (for custom field population)
2. **RCAPlaceTransactionService** adds products to Order (for proper RCA processing)

This hybrid approach provides:
- ✅ Control over Order fields
- ✅ Proper RCA assetization
- ✅ Correct subscription billing fields
- ✅ Testability (can inspect Order before adding products)
