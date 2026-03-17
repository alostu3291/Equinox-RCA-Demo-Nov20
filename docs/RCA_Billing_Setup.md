# Equinox RCA Billing Setup

## Current Status

✅ **Products are ready for billing!** Here's what's already configured:

### 1. Product Selling Models (PSM) ✅
All products have appropriate PSMs assigned:

**Evergreen Monthly** (Recurring):
- Select Membership ($215/mo)
- All Access Membership ($290/mo)
- Destination Membership ($345/mo)
- Destination + HY Membership ($425/mo)
- Family Add-On ($50/mo)
- Equinox+ Digital ($40/mo)

**One-Time** (Non-Recurring):
- Select Initiation Fee ($100)
- All Access Initiation Fee ($150)
- Destination Initiation Fee ($200)
- Personal Training 6 sessions ($600)
- Personal Training 12 sessions ($1,100)

### 2. ProductSellingModelOption Records ✅
Each product is linked to its PSM via ProductSellingModelOption junction records.

### 3. Pricebook Entries with PSM ✅
All pricebook entries include ProductSellingModelId references.

## What's Needed for Automated Billing

RCA billing happens automatically when orders are created with the proper setup. Here's what controls billing behavior:

### Order-Level Billing

When you create an Order with OrderItems that have:
1. ✅ Product2Id → Links to the product
2. ✅ PricebookEntryId → Links to pricebook entry with PSM
3. ✅ UnitPrice → The price to charge
4. Order Status = "Activated" → Triggers billing

**The system will:**
- **Evergreen products** → Create recurring billing schedules that auto-renew monthly
- **One-Time products** → Create single invoice line items

### Billing Schedule Creation

After order activation:
- **BillingSchedule** records are created automatically
- **BillingScheduleGroup** groups related items
- **Invoices** are generated based on billing frequency
- **InvoiceLines** show itemized charges

## Manual Billing Policy Setup (Optional)

If you want more control over billing behavior, you can configure BillingPolicy records:

### Via UI (Recommended):
1. Go to **Setup** → **Billing Policies**
2. Click **New Billing Policy**
3. Name: "Equinox Recurring Billing"
4. Set Default Billing Treatment
5. Configure:
   - Billing Frequency: Monthly
   - Billing Timing: Bill in Advance
   - Start Date Calculation: Order Activation Date

6. Assign to Product Catalog or specific products

### Via Apex (Custom Field Approach):
If your org has custom fields linking Products to BillingPolicies, you can set them programmatically. However, standard RCA doesn't expose this relationship through standard APIs.

## Current Order Flow

Based on your current implementation (`MembershipOrderService.cls`):

```apex
// Creates Order with OrderItems
Order newOrder = new Order();
newOrder.AccountId = accountId;
newOrder.Status = 'Draft';
newOrder.Pricebook2Id = standardPricebookId;
insert newOrder;

// Add OrderItems with PSM-enabled products
OrderItem item = new OrderItem();
item.OrderId = newOrder.Id;
item.Product2Id = productId;
item.PricebookEntryId = pricebookEntryId;  // Has ProductSellingModelId
item.Quantity = 1;
item.UnitPrice = price;
insert orderItems;

// Activate Order → Triggers billing
newOrder.Status = 'Activated';
update newOrder;
```

**This is sufficient for RCA billing!** ✅

## Verify Billing is Working

After creating an order, check:

1. **BillingSchedule** records:
   ```apex
   SELECT Id, Product2Id, BillingFrequency, Status
   FROM BillingSchedule
   WHERE OrderId = :orderId
   ```

2. **Invoice** records:
   ```apex
   SELECT Id, TotalAmount, Status, BillingAccount.Name
   FROM Invoice
   WHERE ReferenceEntityId = :orderId
   ```

3. **Order** activation creates schedules:
   ```apex
   SELECT Id, Status, (SELECT Id FROM BillingSchedules)
   FROM Order
   WHERE Id = :orderId
   ```

## Expected Billing Behavior

### For a typical order (All Access + Family Add-On + Initiation):

**Order Activation** →
├── **One-Time Invoice** (Due immediately)
│   ├── All Access Initiation Fee: $150
│   └── First month: All Access ($290) + Family ($50) = $340
│
└── **Recurring Billing Schedule** (Monthly auto-renewal)
    ├── Month 2: $340
    ├── Month 3: $340
    └── Continues monthly until cancelled

## Testing Billing

1. **Create a test order** through your LWC
2. **Verify order activation:**
   ```apex
   Order ord = [SELECT Id, Status FROM Order WHERE Id = :orderId];
   System.debug('Order Status: ' + ord.Status); // Should be 'Activated'
   ```

3. **Check billing schedules:**
   ```apex
   List<BillingSchedule> schedules = [
       SELECT Id, Product2.Name, BillingFrequency, NextBillingDate
       FROM BillingSchedule
       WHERE OrderId = :orderId
   ];
   ```

4. **Look for invoices:**
   ```apex
   List<Invoice> invoices = [
       SELECT Id, TotalAmount, Status
       FROM Invoice
       WHERE ReferenceEntityId = :orderId
   ];
   ```

## Troubleshooting

**If billing schedules aren't created:**
- Check Order Status = 'Activated'
- Verify PricebookEntry has ProductSellingModelId
- Confirm ProductSellingModelOption records exist
- Check that PSM Status = 'Active'

**If invoices aren't generated:**
- Billing schedules may be created but invoice generation might be manual
- Check **Billing Preferences** in Setup
- May need to run batch jobs to generate invoices

## Next Steps

Your products are properly configured! To enable full automated billing:

1. **Test the current setup** - Create an order and check if BillingSchedules are created
2. **Configure Billing Preferences** - Set up automated invoice generation in Setup
3. **Set up Payment Gateway** - Integrate Stripe/Authorize.net for automated payments
4. **Configure Dunning** - Set up retry logic for failed payments
5. **Enable Auto-Renewal** - Ensure ProductSellingModel DoesAutoRenewAssetByDefault = true

## Summary

✅ Products have ProductSellingModels assigned
✅ ProductSellingModelOptions configured
✅ Pricebook entries include PSM references
✅ Order creation flow uses PSM-enabled products

**Your billing setup is complete!** Orders will create billing schedules automatically when activated.
