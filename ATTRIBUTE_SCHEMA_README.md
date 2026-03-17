# Product Attribute Schema Implementation

This directory contains the complete implementation for product attribute-based filtering and pricing for Equinox memberships.

## 📦 What's Included

### 1. Apex Classes

**Core Services:**
- `ProductAttributeAssignmentService.cls` - Bulk assigns attributes to existing products
- `MembershipSelectorController.cls` - LWC controller for product filtering
- `RCAPricingIntegrationService.cls` - RCA API integration for pricing and orders

**Test Classes:**
- `ProductAttributeAssignmentServiceTest.cls`

### 2. Custom Objects

**Club_Location__c** - Manages Equinox club locations
- Fields: Location_Code__c, Address__c, City__c, State__c, Region__c, Membership_Tier__c, Active__c, Monthly_Base_Price__c, Annual_Base_Price__c

### 3. Lightning Web Components

**membershipSelector** - Multi-step membership selection UI
- Step 1: Select club location
- Step 2: Choose membership type
- Step 3: Add optional services
- Step 4: Review and confirm

### 4. Data & Scripts

- `data/club_locations.csv` - Sample club location data
- `scripts/MigrateProductData.apex` - Execute Anonymous migration script
- `DATA_MIGRATION_PLAN.md` - Complete step-by-step migration guide

---

## 🚀 Quick Start

### Step 1: Deploy Metadata

```bash
cd /Users/alostumbo/EquinoxRCANov20
sf project deploy start --source-dir force-app/main/default --target-org Equinox
```

### Step 2: Create Attribute Definitions

Follow instructions in `DATA_MIGRATION_PLAN.md` Phase 1 to create all 9 attribute definitions in Setup.

### Step 3: Import Club Location Data

```bash
sf data import bulk --sobject Club_Location__c --file data/club_locations.csv --target-org Equinox --wait 10
```

### Step 4: Assign Product Attributes

Copy contents of `scripts/MigrateProductData.apex` and run in Developer Console > Execute Anonymous.

### Step 5: Test LWC Component

1. Go to **App Builder**
2. Add `membershipSelector` component to a page
3. Test the full flow

---

## 📋 Attribute Schema

### Core Attributes

| Attribute | Type | Price Impact | Purpose |
|-----------|------|--------------|---------|
| Club_Location | Multi-Select Picklist | ✅ Yes | Filter products by location |
| Access_Level | Picklist | ✅ Yes | Single Club, Regional, All Access |
| Product_Type | Picklist | ❌ No | Categorize products (membership, add-on, etc.) |
| Membership_Tier | Picklist | ✅ Yes | Standard, Premium, E by Equinox |
| Billing_Frequency | Picklist | ✅ Yes | Monthly, Annual, etc. |
| Promotion_Code | Text | ✅ Yes | Link to promotional offers |
| Requires_Base_Membership | Boolean | ❌ No | Does this product require a base membership? |
| Featured_Product | Boolean | ❌ No | Display as featured in UI |
| Display_Priority | Number | ❌ No | Sort order in UI |

---

## 🔍 How It Works

### Product Filtering Flow

```
1. User selects club location (e.g., "Hudson Yards")
   ↓
2. Query ProductAttribute WHERE Club_Location = 'HUDSON_YARDS_NY' OR 'ALL_LOCATIONS'
   ↓
3. Filter by Product_Type = 'BASE_MEMBERSHIP'
   ↓
4. Display filtered products in LWC
   ↓
5. User selects membership and add-ons
   ↓
6. Call RCA Pricing API with attributes
   ↓
7. Display total price
   ↓
8. Create Order via RCA PlaceOrder API
```

### Attribute-Driven Pricing

When calling RCA APIs, attributes are passed as part of the request:

```apex
Map<String, String> attributes = new Map<String, String>{
    'Club_Location' => 'HUDSON_YARDS_NY',
    'Billing_Frequency' => 'MONTHLY',
    'Membership_Tier' => 'PREMIUM'
};

// RCA pricing rules use these attributes to calculate price
```

---

## 🎯 Product Mapping Examples

### Example 1: Equinox All Access Membership

```
Product Name: Equinox All Access Membership
Attributes:
- Club_Location: ALL_LOCATIONS
- Access_Level: ALL_ACCESS
- Product_Type: BASE_MEMBERSHIP
- Membership_Tier: STANDARD
- Billing_Frequency: MONTHLY (or ANNUAL)
- Requires_Base_Membership: false
- Featured_Product: true
- Display_Priority: 1
```

### Example 2: December Promo (Hudson Yards)

```
Product Name: December Select_HU2
Product Code: DS_HU2
Attributes:
- Club_Location: HUDSON_YARDS_NY
- Access_Level: SINGLE_CLUB
- Product_Type: BASE_MEMBERSHIP
- Membership_Tier: PREMIUM
- Promotion_Code: DEC2025_PROMO
- Billing_Frequency: MONTHLY
- Requires_Base_Membership: false
- Featured_Product: true
- Display_Priority: 5
```

### Example 3: Family Add-on

```
Product Name: Family Add-on Membership
Attributes:
- Club_Location: INHERITS_FROM_BASE
- Access_Level: INHERITS_FROM_BASE
- Product_Type: FAMILY_ADDON
- Requires_Base_Membership: true
- Featured_Product: false
- Display_Priority: 20
```

---

## 🧪 Testing

### Test Product Queries

```apex
// Test location filtering
List<MembershipSelectorController.ProductWrapper> products =
    MembershipSelectorController.getProductsByLocation('HUDSON_YARDS_NY', 'BASE_MEMBERSHIP');

System.debug('Products: ' + products.size());
for (MembershipSelectorController.ProductWrapper p : products) {
    System.debug(p.Name + ' - $' + p.Price);
}
```

### Test Pricing Calculation

```apex
// Test pricing with attributes
MembershipSelectorController.PricingResult result =
    MembershipSelectorController.getProductPrice(
        '01tKZ000000dlK7YAI', // Product ID
        'HUDSON_YARDS_NY',    // Location
        'MONTHLY',            // Billing Frequency
        new List<Id>()        // No add-ons
    );

System.debug('Total Price: $' + result.totalPrice);
```

### Test RCA Integration

```apex
// Test PlaceQuote API with attributes
RCAPricingIntegrationService.PricingRequest request = new RCAPricingIntegrationService.PricingRequest();
request.accountId = '001...'; // Account ID
request.pricebookId = '01s...'; // Pricebook ID
request.baseMembershipProductId = '01t...'; // Product ID
request.quantity = 1;
request.startDate = Date.today();
request.endDate = Date.today().addMonths(12);

request.attributes = new Map<String, String>{
    'Club_Location' => 'HUDSON_YARDS_NY',
    'Billing_Frequency' => 'MONTHLY'
};

RCAPricingIntegrationService.PricingResponse response =
    RCAPricingIntegrationService.calculateMembershipPricing(request);

System.debug('Quote ID: ' + response.quoteId);
System.debug('Total Price: $' + response.totalPrice);
```

---

## 📊 Monitoring & Maintenance

### Check Attribute Coverage

```sql
-- Products with no attributes
SELECT COUNT()
FROM Product2
WHERE IsActive = true
AND Id NOT IN (SELECT ProductId FROM ProductAttribute)

-- Should return 0
```

### Monitor Performance

```sql
-- Check ProductAttribute query performance
SELECT COUNT(), MAX(LastModifiedDate)
FROM ProductAttribute

-- Monitor LWC load times in browser console
```

### Update Attributes

When adding new products or locations:

1. Create new Club_Location__c record
2. Add new location code to Club_Location attribute definition
3. Run attribute assignment for new products:

```apex
ProductAttributeAssignmentService.assignAttributesToAllProducts();
```

---

## 🔧 Troubleshooting

### Issue: LWC Shows No Products

**Check:**
1. Are attribute definitions created?
2. Do products have ProductAttribute records?
3. Is the location code correct?

**Debug:**
```apex
List<ProductAttribute> attrs = [
    SELECT Product2.Name, AttributeDefinition.Name, Value
    FROM ProductAttribute
    WHERE AttributeDefinition.Name = 'Club_Location'
    AND Value = 'HUDSON_YARDS_NY'
];
System.debug('Products with location: ' + attrs.size());
```

### Issue: Pricing Incorrect

**Check:**
1. Are PricebookEntry records configured?
2. Is the billing frequency attribute set correctly?
3. Are RCA pricing rules configured?

**Debug:**
```apex
List<PricebookEntry> entries = [
    SELECT Product2.Name, UnitPrice
    FROM PricebookEntry
    WHERE Product2.Name LIKE '%All Access%'
    AND IsActive = true
];
for (PricebookEntry pbe : entries) {
    System.debug(pbe.Product2.Name + ': $' + pbe.UnitPrice);
}
```

### Issue: RCA API Fails

**Check:**
1. Are PlaceQuote/PlaceOrder APIs enabled?
2. Are product catalogs configured?
3. Are attributes price-impacting?

**Debug:**
```apex
// Check for API errors in debug logs
System.debug(LoggingLevel.ERROR, 'RCA Error: ' + errorMessage);
```

---

## 📚 Additional Resources

- [DATA_MIGRATION_PLAN.md](DATA_MIGRATION_PLAN.md) - Complete migration guide
- [Salesforce RCA Documentation](https://help.salesforce.com/s/articleView?id=sf.revenue_lifecycle_management.htm)
- [Product Attributes Guide](https://help.salesforce.com/s/articleView?id=sf.pcm_attributes.htm)

---

## 🤝 Support

For questions or issues:
1. Review this README
2. Check DATA_MIGRATION_PLAN.md troubleshooting section
3. Review Salesforce debug logs
4. Test with simplified scenarios

---

## ✅ Success Criteria

Your implementation is complete when:

- [ ] All 167 products have attributes assigned
- [ ] All 12 club locations are imported
- [ ] LWC component loads without errors
- [ ] Location filtering returns correct products
- [ ] Pricing calculation is accurate
- [ ] RCA API integration works
- [ ] Sales team can successfully create orders

---

**Version**: 1.0
**Last Updated**: February 2026
**Author**: Claude Code Implementation
