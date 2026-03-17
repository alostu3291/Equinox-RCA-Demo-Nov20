/**
 * Automated Attribute Definition Creation Script
 * Creates all 9 attribute definitions for Equinox membership filtering
 *
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Creating Attribute Definitions...');
System.debug('========================================');

try {
    // First, check if AttributeCategory exists, if not create one
    List<AttributeCategory> existingCategories = [SELECT Id FROM AttributeCategory WHERE Name = 'Equinox Membership Attributes' LIMIT 1];

    AttributeCategory category;
    if (existingCategories.isEmpty()) {
        category = new AttributeCategory(
            Name = 'Equinox Membership Attributes',
            Code = 'EQUINOX_ATTRS',
            Description = 'Attributes for filtering and categorizing Equinox membership products'
        );
        insert category;
        System.debug('✅ Created AttributeCategory: Equinox Membership Attributes');
    } else {
        category = existingCategories[0];
        System.debug('✓ AttributeCategory already exists');
    }

    // Create 9 Attribute Definitions
    List<AttributeDefinition> attrDefs = new List<AttributeDefinition>();

    // 1. Club_Location
    AttributeDefinition clubLocation = new AttributeDefinition();
    clubLocation.Name = 'Club Location';
    clubLocation.Label = 'Club Location';
    clubLocation.DeveloperName = 'Club_Location';
    clubLocation.DataType = 'Text';
    clubLocation.Description = 'Club location filter for membership products';
    clubLocation.IsRequired = false;
    clubLocation.IsActive = true;
    attrDefs.add(clubLocation);

    // 2. Access_Level
    AttributeDefinition accessLevel = new AttributeDefinition();
    accessLevel.Name = 'Access Level';
    accessLevel.Label = 'Access Level';
    accessLevel.DeveloperName = 'Access_Level';
    accessLevel.DataType = 'Text';
    accessLevel.Description = 'Membership access level (All Access, Single Club, Regional)';
    accessLevel.IsRequired = false;
    accessLevel.IsActive = true;
    attrDefs.add(accessLevel);

    // 3. Product_Type
    AttributeDefinition productType = new AttributeDefinition();
    productType.Name = 'Product Type';
    productType.Label = 'Product Type';
    productType.DeveloperName = 'Product_Type';
    productType.DataType = 'Text';
    productType.Description = 'Category of product (Base Membership, Family Addon, etc.)';
    productType.IsRequired = true;
    productType.IsActive = true;
    attrDefs.add(productType);

    // 4. Membership_Tier
    AttributeDefinition membershipTier = new AttributeDefinition();
    membershipTier.Name = 'Membership Tier';
    membershipTier.Label = 'Membership Tier';
    membershipTier.DeveloperName = 'Membership_Tier';
    membershipTier.DataType = 'Text';
    membershipTier.Description = 'Tier level (Standard, Premium, E by Equinox)';
    membershipTier.IsRequired = false;
    membershipTier.IsActive = true;
    attrDefs.add(membershipTier);

    // 5. Billing_Frequency
    AttributeDefinition billingFrequency = new AttributeDefinition();
    billingFrequency.Name = 'Billing Frequency';
    billingFrequency.Label = 'Billing Frequency';
    billingFrequency.DeveloperName = 'Billing_Frequency';
    billingFrequency.DataType = 'Text';
    billingFrequency.Description = 'How often member is billed (Monthly, Annual)';
    billingFrequency.IsRequired = false;
    billingFrequency.IsActive = true;
    attrDefs.add(billingFrequency);

    // 6. Promotion_Code
    AttributeDefinition promotionCode = new AttributeDefinition();
    promotionCode.Name = 'Promotion Code';
    promotionCode.Label = 'Promotion Code';
    promotionCode.DeveloperName = 'Promotion_Code';
    promotionCode.DataType = 'Text';
    promotionCode.Description = 'Promotional offer code';
    promotionCode.IsRequired = false;
    promotionCode.IsActive = true;
    attrDefs.add(promotionCode);

    // 7. Requires_Base_Membership
    AttributeDefinition requiresBase = new AttributeDefinition();
    requiresBase.Name = 'Requires Base Membership';
    requiresBase.Label = 'Requires Base Membership';
    requiresBase.DeveloperName = 'Requires_Base_Membership';
    requiresBase.DataType = 'Boolean';
    requiresBase.Description = 'Does this product require a base membership?';
    requiresBase.IsRequired = false;
    requiresBase.IsActive = true;
    attrDefs.add(requiresBase);

    // 8. Featured_Product
    AttributeDefinition featuredProduct = new AttributeDefinition();
    featuredProduct.Name = 'Featured Product';
    featuredProduct.Label = 'Featured Product';
    featuredProduct.DeveloperName = 'Featured_Product';
    featuredProduct.DataType = 'Boolean';
    featuredProduct.Description = 'Display this product prominently in UI';
    featuredProduct.IsRequired = false;
    featuredProduct.IsActive = true;
    attrDefs.add(featuredProduct);

    // 9. Display_Priority
    AttributeDefinition displayPriority = new AttributeDefinition();
    displayPriority.Name = 'Display Priority';
    displayPriority.Label = 'Display Priority';
    displayPriority.DeveloperName = 'Display_Priority';
    displayPriority.DataType = 'Number';
    displayPriority.Description = 'Sort order for UI display (lower = higher priority)';
    displayPriority.IsRequired = false;
    displayPriority.IsActive = true;
    attrDefs.add(displayPriority);

    // Insert all attribute definitions
    insert attrDefs;

    System.debug('');
    System.debug('✅ SUCCESS! Created ' + attrDefs.size() + ' Attribute Definitions:');
    for (AttributeDefinition attr : attrDefs) {
        System.debug('  ✓ ' + attr.Name + ' (' + attr.DeveloperName + ') - ' + attr.DataType);
    }

    System.debug('');
    System.debug('========================================');
    System.debug('📋 NEXT STEPS:');
    System.debug('1. Verify attributes in Setup > Product Catalog > Attribute Definitions');
    System.debug('2. Run: ProductAttributeAssignmentService.assignAttributesToAllProducts()');
    System.debug('3. Test the membershipSelector LWC component');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Stack Trace: ' + e.getStackTraceString());
    System.debug('');
    System.debug('This might mean:');
    System.debug('1. Required fields are missing (check field API names)');
    System.debug('2. You need to create AttributeCategory first');
    System.debug('3. AttributeDefinition requires specific permissions');
    System.debug('');
    System.debug('Alternative: Create manually in Setup > Product Catalog > Attribute Definitions');
}
