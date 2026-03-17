# PlaceSalesTransaction API Investigation

## Goal
Create a Flow that adds products to an existing Order using RCA PlaceSalesTransaction API, similar to the "Add QuoteLineItem to Quote" pattern.

## What We Tried

### Approach 1: Create Only New Records (OrderAction + OrderItems)
- Built graph with only NEW records to create
- Referenced existing Order ID directly in fieldValues
- **Result**: `Attempt to de-reference a null object` (System Code)

### Approach 2: Pass Order ID as Context Parameter
- Used the 5-parameter execute() method
- Passed Order ID as the `String id` parameter
- **Result**: Same null pointer exception

### Approach 3: Include Order in Graph with PATCH Method
- Added Order to graph using `PATCH` method with existing ID
- Used graph references `@{refOrder.id}` for child records
- **Result**: Same null pointer exception

### Approach 4: Include AppUsageAssignment
- Added AppUsageAssignment with `AppUsageType='RevenueLifecycleManagement'`
- **Result**: Same null pointer exception

### Approach 5: Query ProductSellingModel and Set Subscription Fields
- Queried ProductSellingModel from PricebookEntry
- Set `BillingFrequency2` and `PeriodBoundary` for Evergreen products
- **Result**: Fields are set correctly, but still same null pointer exception

## Error Pattern

Every approach results in the same error:
```
❌ Exception: Attempt to de-reference a null object
Stack trace: (System Code)
Class.PlaceSalesTransactionFlowAction.placeSalesTransaction: line XX
```

The error occurs inside Salesforce's RCA API implementation, not in our code. This suggests:
1. The API may not support adding items to existing Orders
2. There's a required field/configuration we're missing
3. The API is designed only for creating complete new transactions

## Code Structure Attempted

```apex
// Query Order
Order fullOrder = [SELECT Id, AccountId, Pricebook2Id, EffectiveDate, Status, Type FROM Order WHERE Id = :orderId LIMIT 1];

// Build graph
List<RevSalesTrxn.RecordWithReferenceRequest> records = new List<RevSalesTrxn.RecordWithReferenceRequest>();

// Option A: Order with PATCH
RevSalesTrxn.RecordResource orderResource = new RevSalesTrxn.RecordResource(Schema.Order.SObjectType, 'PATCH', fullOrder.Id);
records.add(new RevSalesTrxn.RecordWithReferenceRequest('refOrder', orderResource));

// OrderAction with graph reference
RevSalesTrxn.RecordResource actionResource = new RevSalesTrxn.RecordResource(Schema.OrderAction.SObjectType, 'POST');
actionResource.fieldValues = new Map<String, Object>{
    'OrderId' => '@{refOrder.id}',
    'Type' => 'Add'
};
records.add(new RevSalesTrxn.RecordWithReferenceRequest('refOrderAction', actionResource));

// OrderItems with graph references + subscription fields
for (OrderItem oi : orderItems) {
    RevSalesTrxn.RecordResource itemResource = new RevSalesTrxn.RecordResource(Schema.OrderItem.SObjectType, 'POST');
    itemResource.fieldValues = new Map<String, Object>{
        'OrderId' => '@{refOrder.id}',
        'OrderActionId' => '@{refOrderAction.id}',
        'Product2Id' => oi.Product2Id,
        'PricebookEntryId' => oi.PricebookEntryId,
        'Quantity' => oi.Quantity,
        'UnitPrice' => oi.UnitPrice,
        'ListPrice' => oi.ListPrice,
        'ServiceDate' => String.valueOf(oi.ServiceDate),
        'BillingFrequency2' => 'Monthly',  // For Evergreen products
        'PeriodBoundary' => 'Anniversary'
    };
    records.add(new RevSalesTrxn.RecordWithReferenceRequest('refOrderItem' + i, itemResource));
}

// Build and execute
RevSalesTrxn.GraphRequest graphRequest = new RevSalesTrxn.GraphRequest('orderGraph', records);
RevSalesTrxn.PlaceSalesTransactionResponse response = RevSalesTrxn.PlaceSalesTransactionExecutor.execute(
    graphRequest,
    RevSalesTrxn.PricingPreferenceEnum.SYSTEM,
    RevSalesTrxn.ConfigurationExecutionEnum.SYSTEM,
    null,
    fullOrder.Id  // Context Order ID
);
```

**Result**: Null pointer exception

## Alternative Approaches

### Option 1: HTTP Callout to PlaceTransaction API (WORKING)
The `RCAPlaceTransactionService.cls` and `RCAPlaceOrderService.cls` classes use HTTP callouts and **DO work**:
- Uses Named Credential for authentication
- Makes REST API call to `/services/data/v65.0/commerce/sale/order`
- Successfully creates Orders with OrderItems
- Properly sets subscription fields based on ProductSellingModel

**Files:**
- `force-app/main/default/classes/RCAPlaceOrderService.cls` ✅ WORKING
- `force-app/main/default/classes/RCAPlaceTransactionService.cls` ✅ WORKING

**Trade-off:** Requires Named Credential configuration (user initially didn't want this approach)

### Option 2: Direct DML with Triggers
- Create OrderAction and OrderItems via standard DML
- Use triggers or platform events to invoke RCA assetization
- Manually set subscription fields based on ProductSellingModel

### Option 3: Standard OrderProduct Creation
- Use standard Salesforce Order Product creation
- May not trigger RCA assetization properly
- Would need custom logic for subscription fields

### Option 4: Contact Salesforce Support
- The PlaceSalesTransactionExecutor API is part of StandardApexLibrary
- May need Salesforce documentation or support to understand proper usage
- Possible that API doesn't support the "add to existing Order" use case

## Recommendation

Given that:
1. PlaceSalesTransactionExecutor consistently fails with null pointer
2. HTTP callout approach (PlaceOrder API) works successfully
3. We've exhausted reasonable troubleshooting approaches

**Recommended Path Forward:**

1. **Use HTTP Callout Approach** - The `RCAPlaceOrderService.cls` implementation works and properly sets all required fields including `BillingFrequency2` and `PeriodBoundary`

2. **Create Flow Wrapper** - Wrap the HTTP callout service in an Invocable method that the Flow can call

3. **Configure Named Credential** - One-time setup in the org

This approach is proven to work and follows Salesforce's documented REST API patterns.

## Files Created

| File | Status | Notes |
|------|--------|-------|
| `PlaceSalesTransactionFlowAction.cls` | ⚠️  Not Working | Multiple approaches attempted, all fail with null pointer |
| `Add_Products_To_Order_PlaceTransaction.flow` | ⚠️  Not Working | Flow structure is correct, but Apex action fails |
| `TestFlowWithRCAAPI.apex` | ✅ Created | Test script for debugging |
| `RCAPlaceOrderService.cls` | ✅ Working | HTTP callout approach (alternative) |
| `RCAPlaceTransactionService.cls` | ✅ Working | HTTP callout approach (alternative) |

## Conclusion

The PlaceSalesTransactionExecutor API appears to either:
1. Not support adding items to existing Orders
2. Require undocumented configuration or data structure
3. Have a bug in the Salesforce implementation

Without access to Salesforce documentation or support for this managed API, the HTTP callout approach remains the most reliable solution.
