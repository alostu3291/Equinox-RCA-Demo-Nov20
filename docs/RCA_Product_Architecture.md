# Equinox RCA Product Architecture

## Executive Summary

This document outlines the recommended approach for implementing Equinox membership products in Salesforce Revenue Cloud Advanced (RCA).

## Current State

- **167+ Active Products** - Location-specific variants (e.g., December Select_HU12)
- **Product Catalog** - "Equinox Memberships" catalog exists
- **Pricing** - Standard pricebook entries (~$150-300/month)
- **Issue** - Products are location-specific duplicates, not attribute-driven

## Recommended Architecture

### Product Structure (Simplified Approach)

#### **Base Products (4)**

| Product Name | Product Code | Selling Model | Monthly Price | Initiation Fee |
|--------------|--------------|---------------|---------------|----------------|
| Select Membership | EQ_SELECT | Evergreen Monthly | $215 | See initiation products |
| All Access Membership | EQ_ALL_ACCESS | Evergreen Monthly | $290 | See initiation products |
| Destination Membership | EQ_DESTINATION | Evergreen Monthly | $345 | See initiation products |
| Destination + HY Membership | EQ_DEST_HY | Evergreen Monthly | $425 | N/A |

**Product Attributes:**
- Equinox_Product_Type: "Base Membership"
- Equinox_Membership_Tier: "Select" / "All Access" / "Destination" / "Destination+HY"
- Equinox_Access_Level: "Single Club" / "All Access" / "Destination"
- Equinox_Club_Location: "ALL_LOCATIONS" (filtered by user selection)

#### **Initiation Fee Products (3)**

| Product Name | Product Code | Selling Model | Price |
|--------------|--------------|---------------|-------|
| Select Initiation Fee | EQ_SELECT_INIT | One-Time | $100 |
| All Access Initiation Fee | EQ_AA_INIT | One-Time | $150 |
| Destination Initiation Fee | EQ_DEST_INIT | One-Time | $200 |

**Product Attributes:**
- Equinox_Product_Type: "Initiation Fee"
- Equinox_Requires_Base_Membership: True
- Equinox_Membership_Tier: Links to base membership

#### **Add-On Products (4+)**

| Product Name | Product Code | Selling Model | Price |
|--------------|--------------|---------------|-------|
| Family Add-On | EQ_FAMILY | Evergreen Monthly | $50/mo |
| Personal Training (6 sessions) | EQ_PT_6 | One-Time | $600 |
| Personal Training (12 sessions) | EQ_PT_12 | One-Time | $1,100 |
| Equinox+ Digital | EQ_DIGITAL | Evergreen Monthly | $40/mo |

**Product Attributes:**
- Equinox_Product_Type: "Add-On"
- Equinox_Requires_Base_Membership: True

### Location Handling

**Current Approach (Location-Specific Products):**
- Keep existing December Select_HU12, December Select_KB, etc.
- Use Product Attributes to tag with Equinox_Club_Location
- Filter products based on user's club selection
- More products to manage, but simpler implementation

**Future Approach (Price Dimensions):**
- Single product: "Select Membership"
- Multiple Price Dimensions based on Location
- Requires RCA Price Dimensions configuration
- Cleaner product catalog, more complex setup

**Recommendation:** Start with current approach, migrate to Price Dimensions in Phase 2.

## Implementation Plan

### Phase 1: Attribute-Based Filtering (Current)

1. **Create Product Attributes** ✅ (Already done)
   - 9 attributes created via Apex script

2. **Assign Attributes to Existing Products**
   ```apex
   // Use ProductAttributeAssignmentService
   ProductAttributeAssignmentService.assignAttributesToAllProducts();
   ```

3. **Update LWC to Filter by Attributes**
   ```javascript
   // Query products via Apex based on:
   // - Selected location (Equinox_Club_Location)
   // - Product type (Equinox_Product_Type = "Base Membership")
   // - Active status
   ```

4. **Build Order Creation Flow**
   - Use RCA PlaceOrder API
   - Create Quote with base membership + add-ons + initiation fee
   - Set proper Product Selling Models
   - Configure auto-renewal for Evergreen products

### Phase 2: Standardize Product Catalog

1. **Create Consolidated Products**
   - 4 base memberships (not location-specific)
   - 3 initiation fees
   - 4+ add-ons

2. **Configure Price Dimensions**
   - Location-based pricing
   - Promo code discounts
   - Annual billing discounts

3. **Set Up Product Relationships**
   - Product bundles (membership + initiation)
   - Required products (add-ons require base)
   - Upsell/cross-sell recommendations

4. **Migrate Existing Data**
   - Map old location-specific products to new structure
   - Update existing orders/subscriptions
   - Maintain historical reporting

### Phase 3: Advanced RCA Features

1. **Configure Auto-Renewal Logic**
   - Evergreen billing schedules
   - Payment method storage
   - Failed payment handling

2. **Implement Proration**
   - Mid-cycle upgrades/downgrades
   - Add-on additions during billing period
   - Refund handling

3. **Revenue Recognition**
   - Deferred revenue for prepaid items
   - Monthly revenue recognition schedules
   - Financial reporting

## Order Creation Flow

### Current Implementation (Mock)

```javascript
// membershipSelector.js - dispatches event
handleCheckout() {
    this.dispatchEvent(new CustomEvent('checkout', {
        detail: {
            tierName: 'All Access',
            monthlyPrice: 290,
            initiationFee: 150,
            addOns: [{ id: 'family', price: 50 }],
            totalMonthly: 340,
            totalDueToday: 490
        }
    }));
}

// checkoutFlow.js - mock order processing
processOrder() {
    // TODO: Call Apex controller
    // TODO: Use RCA PlaceOrder API
    this.orderNumber = 'EQ-' + Date.now();
}
```

### Future Implementation (RCA Integration)

```apex
// MembershipOrderService.cls
public class MembershipOrderService {

    public static OrderResult createMembershipOrder(OrderRequest request) {
        // 1. Create or find Account/Contact
        Account member = findOrCreateMember(request.email);

        // 2. Build Quote with RCA PlaceQuote API
        PlaceQuote.GraphResource graph = buildQuoteGraph(
            member.Id,
            request.tierProductId,
            request.initiationFeeProductId,
            request.addOnProductIds,
            request.locationCode,
            request.promoCode
        );

        PlaceQuote.PlaceQuoteResponse quoteResponse =
            PlaceQuote.PlaceQuoteRLMApexProcessor.execute(
                PlaceQuote.PricingPreferenceEnum.System,
                graph,
                PlaceQuote.ConfigurationInputEnum.Skip,
                configOptions
            );

        // 3. Convert Quote to Order with PlaceOrder API
        PlaceOrder.GraphResource orderGraph = buildOrderGraph(quoteResponse);

        PlaceOrder.PlaceOrderResponse orderResponse =
            PlaceOrder.PlaceOrderRLMApexProcessor.execute(orderGraph);

        // 4. Process Payment
        PaymentResult payment = processPayment(
            member.Id,
            orderResponse.OrderId,
            request.paymentInfo,
            request.totalDueToday
        );

        // 5. Set Up Auto-Renewal
        setupRecurringBilling(
            member.Id,
            orderResponse.OrderId,
            request.paymentMethodId
        );

        return new OrderResult(
            orderResponse.OrderId,
            payment.transactionId,
            'SUCCESS'
        );
    }
}
```

## Key RCA Objects

| Object | Purpose | Usage in Equinox |
|--------|---------|------------------|
| **Product2** | Product definition | Base memberships, add-ons, fees |
| **ProductSellingModel** | Billing model | Evergreen Monthly, One-Time |
| **AttributeDefinition** | Product attributes | Location, tier, access level |
| **ProductAttribute** | Attribute values | Assigned to each product |
| **PricebookEntry** | Product pricing | Monthly fees, initiation costs |
| **Quote** | Pricing calculation | Calculate totals before order |
| **Order** | Purchase record | Membership purchase |
| **OrderItem** | Line items | Membership, fees, add-ons |
| **Contract** | Subscription | Auto-renewal tracking |

## Benefits of This Approach

### Immediate (Phase 1)
- ✅ Use existing products
- ✅ Attribute-based filtering works now
- ✅ Minimal disruption to current setup
- ✅ Quick time to value

### Medium Term (Phase 2)
- 📦 Cleaner product catalog
- 🎯 Centralized pricing management
- 🔄 Easier to add new locations
- 📊 Better reporting and analytics

### Long Term (Phase 3)
- 💰 Automated billing and renewals
- 📈 Revenue recognition compliance
- 🚀 Scalable for growth
- 🔌 Integrated with payment gateways

## Next Steps

1. **Complete Attribute Assignment**
   ```bash
   # Run in Developer Console
   ProductAttributeAssignmentService.assignAttributesToAllProducts();
   ```

2. **Update LWC to Use Real Products**
   - Modify `MembershipSelectorController.getProductsByLocation()`
   - Filter by location and product type attributes
   - Return real Product2 records instead of hardcoded data

3. **Implement RCA Order Creation**
   - Create `MembershipOrderService` class
   - Integrate PlaceQuote and PlaceOrder APIs
   - Connect to payment gateway

4. **Test End-to-End Flow**
   - Select club location
   - Choose membership tier
   - Add add-ons
   - Complete checkout
   - Verify order, payment, and subscription creation

## Reference Documentation

- [Salesforce RCA Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.revenue_cloud_advanced.meta/revenue_cloud_advanced/)
- [PlaceQuote API Reference](https://developer.salesforce.com/docs/atlas.en-us.revenue_cloud_advanced.meta/revenue_cloud_advanced/rca_placequote_apex_api.htm)
- [PlaceOrder API Reference](https://developer.salesforce.com/docs/atlas.en-us.revenue_cloud_advanced.meta/revenue_cloud_advanced/rca_placeorder_apex_api.htm)
- [Product Selling Models](https://help.salesforce.com/s/articleView?id=sf.product_selling_models.htm)
