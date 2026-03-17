# Data Migration Plan: Product Attribute Assignment

This document outlines the step-by-step plan to migrate your existing Equinox products to the new attribute-based schema.

## Overview

**Goal**: Assign product attributes to 167 existing products to enable location-based filtering and dynamic pricing.

**Estimated Time**: 4-6 hours total
- **Phase 1**: Attribute Definition Setup (1 hour)
- **Phase 2**: Club Location Data Import (1 hour)
- **Phase 3**: Product Attribute Assignment (2-3 hours)
- **Phase 4**: Testing & Validation (1-2 hours)

---

## Pre-Requisites

✅ Deploy all metadata:
```bash
sf project deploy start --source-dir force-app/main/default
```

✅ Verify deployment successful:
```bash
sf project deploy report
```

---

## Phase 1: Create Attribute Definitions

### Step 1.1: Navigate to Attribute Setup

1. Go to **Setup** → Search for "Product Catalog Management"
2. Click **Attribute Definitions**
3. Create each attribute below

### Step 1.2: Create Core Attributes

#### Attribute 1: Club_Location
```
Name: Club_Location
Label: Club Location
Data Type: Multi-Select Picklist
Price Impacting: ✅ Yes
Active: ✅ Yes

Picklist Values:
ALL_LOCATIONS
HUDSON_YARDS_NY
KIPS_BAY_NY
BROOKLYN_NY
BROOKLINE_MA
SAN_JOSE_CA
SANTA_MONICA_CA
PALO_ALTO_CA
CHICAGO_IL
SEATTLE_WA
MIAMI_FL
AUSTIN_TX
DALLAS_TX
USER_SELECTED
```

#### Attribute 2: Access_Level
```
Name: Access_Level
Label: Access Level
Data Type: Picklist
Price Impacting: ✅ Yes
Active: ✅ Yes

Picklist Values:
SINGLE_CLUB
REGIONAL
ALL_ACCESS
E_BY_EQUINOX
DESTINATION
INHERITS_FROM_BASE
```

#### Attribute 3: Product_Type
```
Name: Product_Type
Label: Product Type
Data Type: Picklist
Price Impacting: ❌ No
Active: ✅ Yes

Picklist Values:
BASE_MEMBERSHIP
FAMILY_ADDON
TRIAL_MEMBERSHIP
PERSONAL_TRAINING
GROUP_CLASS
DIGITAL_SERVICE
WELLNESS_SERVICE
INITIATION_FEE
RETAIL_CREDIT
GUEST_PASS
```

#### Attribute 4: Membership_Tier
```
Name: Membership_Tier
Label: Membership Tier
Data Type: Picklist
Price Impacting: ✅ Yes
Active: ✅ Yes

Picklist Values:
STANDARD
PREMIUM
E_BY_EQUINOX
CORPORATE
```

#### Attribute 5: Billing_Frequency
```
Name: Billing_Frequency
Label: Billing Frequency
Data Type: Picklist
Price Impacting: ✅ Yes
Active: ✅ Yes

Picklist Values:
MONTHLY
QUARTERLY
SEMI_ANNUAL
ANNUAL
ONE_TIME
```

#### Attribute 6: Promotion_Code
```
Name: Promotion_Code
Label: Promotion Code
Data Type: Text
Max Length: 50
Price Impacting: ✅ Yes
Active: ✅ Yes
```

#### Attribute 7: Requires_Base_Membership
```
Name: Requires_Base_Membership
Label: Requires Base Membership
Data Type: Boolean (Checkbox)
Price Impacting: ❌ No
Active: ✅ Yes
```

#### Attribute 8: Featured_Product
```
Name: Featured_Product
Label: Featured Product
Data Type: Boolean (Checkbox)
Price Impacting: ❌ No
Active: ✅ Yes
```

#### Attribute 9: Display_Priority
```
Name: Display_Priority
Label: Display Priority
Data Type: Number
Decimal Places: 0
Price Impacting: ❌ No
Active: ✅ Yes
```

---

## Phase 2: Import Club Location Data

### Step 2.1: Prepare Club Location CSV

Create a file `club_locations.csv`:

```csv
Name,Location_Code__c,Address__c,City__c,State__c,Region__c,Membership_Tier__c,Active__c,Monthly_Base_Price__c,Annual_Base_Price__c
Equinox Hudson Yards,HUDSON_YARDS_NY,"30 Hudson Yards",New York,NY,NORTHEAST,PREMIUM,true,300,3000
Equinox Kips Bay,KIPS_BAY_NY,"300 E 30th St",New York,NY,NORTHEAST,STANDARD,true,250,2500
Equinox Brooklyn,BROOKLYN_NY,"194 Joralemon St",Brooklyn,NY,NORTHEAST,STANDARD,true,250,2500
Equinox Brookline,BROOKLINE_MA,"1330 Beacon St",Brookline,MA,NORTHEAST,STANDARD,true,250,2500
Equinox San Jose,SAN_JOSE_CA,"The Row Santana Row",San Jose,CA,WEST_COAST,STANDARD,true,250,2500
Equinox Santa Monica,SANTA_MONICA_CA,"234 Santa Monica Blvd",Santa Monica,CA,WEST_COAST,PREMIUM,true,280,2800
Equinox Palo Alto,PALO_ALTO_CA,"1 Stanford Shopping Center",Palo Alto,CA,WEST_COAST,PREMIUM,true,280,2800
Equinox Chicago,CHICAGO_IL,"900 N Michigan Ave",Chicago,IL,MIDWEST,STANDARD,true,250,2500
Equinox Seattle,SEATTLE_WA,"1730 Minor Ave",Seattle,WA,WEST_COAST,STANDARD,true,250,2500
Equinox Miami,MIAMI_FL,"1435 Brickell Ave",Miami,FL,SOUTH,PREMIUM,true,280,2800
Equinox Austin,AUSTIN_TX,"400 Colorado St",Austin,TX,SOUTH,STANDARD,true,250,2500
Equinox Dallas,DALLAS_TX,"3400 McKinney Ave",Dallas,TX,SOUTH,STANDARD,true,250,2500
```

### Step 2.2: Import Using Data Loader or CLI

**Option A: Using Salesforce CLI**
```bash
sf data import bulk --sobject Club_Location__c --file club_locations.csv --target-org Equinox --wait 10
```

**Option B: Using Data Loader**
1. Open Data Loader
2. Select "Insert"
3. Choose `Club_Location__c` object
4. Select your CSV file
5. Map fields
6. Execute import

---

## Phase 3: Assign Product Attributes

### Step 3.1: Execute Attribute Assignment

Run the following in **Execute Anonymous** (Developer Console):

```apex
// Assign attributes to all products
ProductAttributeAssignmentService.assignAttributesToAllProducts();
```

This will:
- Process all 167 active products
- Assign attributes based on product name patterns
- Create ~1,500+ ProductAttribute records

### Step 3.2: Verify Attribute Assignment

```sql
-- Check how many attributes were created
SELECT COUNT() FROM ProductAttribute

-- Check attributes for a specific product
SELECT Product2.Name, AttributeDefinition.Name, Value
FROM ProductAttribute
WHERE Product2.Name = 'Equinox All Access Membership'

-- Check products missing attributes
SELECT Id, Name
FROM Product2
WHERE IsActive = true
AND Id NOT IN (SELECT ProductId FROM ProductAttribute)
```

### Step 3.3: Manual Adjustments

Some products may need manual review:

1. **December Promotions** - Verify location codes are correct
2. **Trial Memberships** - Confirm trial settings
3. **Custom Products** - Any non-standard products

---

## Phase 4: Testing & Validation

### Step 4.1: Test Product Queries

```apex
// Test location-based filtering
List<Product2> hudsonYardsProducts = MembershipSelectorController.getProductsByLocation(
    'HUDSON_YARDS_NY',
    'BASE_MEMBERSHIP'
);
System.debug('Hudson Yards Memberships: ' + hudsonYardsProducts.size());

// Test pricing
MembershipSelectorController.PricingResult pricing = MembershipSelectorController.getProductPrice(
    '01tKZ000000dlK7YAI', // Product ID
    'HUDSON_YARDS_NY',
    'MONTHLY',
    null
);
System.debug('Total Price: ' + pricing.totalPrice);
```

### Step 4.2: Test LWC Component

1. Add `membershipSelector` component to an App Page
2. Navigate to the page
3. Test full flow:
   - Select location
   - Choose membership
   - Add add-ons
   - Review pricing

### Step 4.3: Validation Checklist

- [ ] All 167 products have at least 2 attributes
- [ ] Location filtering works correctly
- [ ] Product type filtering works
- [ ] Pricing calculation is accurate
- [ ] LWC component loads without errors
- [ ] All club locations are active

---

## Rollback Plan

If something goes wrong:

### Rollback Step 1: Delete Product Attributes
```apex
List<ProductAttribute> attrs = [SELECT Id FROM ProductAttribute];
delete attrs;
```

### Rollback Step 2: Delete Club Locations
```apex
List<Club_Location__c> locations = [SELECT Id FROM Club_Location__c];
delete locations;
```

### Rollback Step 3: Delete Attribute Definitions
Navigate to **Setup** → **Attribute Definitions** → Delete each definition manually

---

## Post-Migration Tasks

After successful migration:

### 1. Create Product Catalog Assignments
Link products to "Equinox Memberships" catalog

### 2. Configure Pricing Rules
Set up RCA pricing rules based on attributes

### 3. Train Sales Team
- How to use the membership selector
- Understanding attribute-based filtering

### 4. Monitor Performance
- Query performance on ProductAttribute
- LWC load times

---

## Troubleshooting

### Issue: AttributeDefinition not found
**Solution**: Ensure all attribute definitions are created in Step 1.2

### Issue: Products not appearing in filter
**Solution**: Check ProductAttribute records exist for that product

### Issue: Pricing calculation fails
**Solution**: Verify PricebookEntry records exist for all products

### Issue: LWC doesn't load
**Solution**: Check browser console for errors, verify Apex class deployment

---

## Support

For issues during migration:
1. Check System Debug logs
2. Review this document's Troubleshooting section
3. Re-run specific phases as needed

