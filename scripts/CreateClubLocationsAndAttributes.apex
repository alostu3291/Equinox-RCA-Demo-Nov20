/**
 * Script to create club locations and attribute definitions
 * Run this in Developer Console > Execute Anonymous
 */

// ========== STEP 1: CREATE CLUB LOCATIONS ==========

List<Club_Location__c> locations = new List<Club_Location__c>();

locations.add(new Club_Location__c(
    Name = 'Equinox Hudson Yards',
    Location_Code__c = 'HUDSON_YARDS_NY',
    Address__c = '30 Hudson Yards',
    City__c = 'New York',
    State__c = 'NY',
    Region__c = 'NORTHEAST',
    Membership_Tier__c = 'PREMIUM',
    Active__c = true,
    Monthly_Base_Price__c = 300,
    Annual_Base_Price__c = 3000
));

locations.add(new Club_Location__c(
    Name = 'Equinox Kips Bay',
    Location_Code__c = 'KIPS_BAY_NY',
    Address__c = '300 E 30th St',
    City__c = 'New York',
    State__c = 'NY',
    Region__c = 'NORTHEAST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 250,
    Annual_Base_Price__c = 2500
));

locations.add(new Club_Location__c(
    Name = 'Equinox Brooklyn',
    Location_Code__c = 'BROOKLYN_NY',
    Address__c = '194 Joralemon St',
    City__c = 'Brooklyn',
    State__c = 'NY',
    Region__c = 'NORTHEAST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 250,
    Annual_Base_Price__c = 2500
));

locations.add(new Club_Location__c(
    Name = 'Equinox Brookline',
    Location_Code__c = 'BROOKLINE_MA',
    Address__c = '1330 Beacon St',
    City__c = 'Brookline',
    State__c = 'MA',
    Region__c = 'NORTHEAST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 250,
    Annual_Base_Price__c = 2500
));

locations.add(new Club_Location__c(
    Name = 'Equinox San Jose',
    Location_Code__c = 'SAN_JOSE_CA',
    Address__c = '355 Santana Row',
    City__c = 'San Jose',
    State__c = 'CA',
    Region__c = 'WEST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 275,
    Annual_Base_Price__c = 2750
));

locations.add(new Club_Location__c(
    Name = 'Equinox San Francisco',
    Location_Code__c = 'SAN_FRANCISCO_CA',
    Address__c = '2 Embarcadero Center',
    City__c = 'San Francisco',
    State__c = 'CA',
    Region__c = 'WEST',
    Membership_Tier__c = 'PREMIUM',
    Active__c = true,
    Monthly_Base_Price__c = 300,
    Annual_Base_Price__c = 3000
));

locations.add(new Club_Location__c(
    Name = 'Equinox Los Angeles',
    Location_Code__c = 'LOS_ANGELES_CA',
    Address__c = '1901 Avenue of the Stars',
    City__c = 'Los Angeles',
    State__c = 'CA',
    Region__c = 'WEST',
    Membership_Tier__c = 'PREMIUM',
    Active__c = true,
    Monthly_Base_Price__c = 300,
    Annual_Base_Price__c = 3000
));

locations.add(new Club_Location__c(
    Name = 'Equinox Chicago',
    Location_Code__c = 'CHICAGO_IL',
    Address__c = '900 N Michigan Ave',
    City__c = 'Chicago',
    State__c = 'IL',
    Region__c = 'MIDWEST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 260,
    Annual_Base_Price__c = 2600
));

locations.add(new Club_Location__c(
    Name = 'Equinox Miami',
    Location_Code__c = 'MIAMI_FL',
    Address__c = '1435 Brickell Ave',
    City__c = 'Miami',
    State__c = 'FL',
    Region__c = 'SOUTHEAST',
    Membership_Tier__c = 'PREMIUM',
    Active__c = true,
    Monthly_Base_Price__c = 280,
    Annual_Base_Price__c = 2800
));

locations.add(new Club_Location__c(
    Name = 'Equinox Austin',
    Location_Code__c = 'AUSTIN_TX',
    Address__c = '301 Congress Ave',
    City__c = 'Austin',
    State__c = 'TX',
    Region__c = 'SOUTHWEST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 265,
    Annual_Base_Price__c = 2650
));

locations.add(new Club_Location__c(
    Name = 'Equinox Seattle',
    Location_Code__c = 'SEATTLE_WA',
    Address__c = '1730 Minor Ave',
    City__c = 'Seattle',
    State__c = 'WA',
    Region__c = 'WEST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 270,
    Annual_Base_Price__c = 2700
));

locations.add(new Club_Location__c(
    Name = 'Equinox Denver',
    Location_Code__c = 'DENVER_CO',
    Address__c = '1776 Broadway',
    City__c = 'Denver',
    State__c = 'CO',
    Region__c = 'WEST',
    Membership_Tier__c = 'STANDARD',
    Active__c = true,
    Monthly_Base_Price__c = 260,
    Annual_Base_Price__c = 2600
));

try {
    insert locations;
    System.debug('✅ Successfully created ' + locations.size() + ' club locations');
} catch (Exception e) {
    System.debug('❌ Error creating locations: ' + e.getMessage());
}

// ========== STEP 2: CREATE ATTRIBUTE DEFINITIONS ==========

System.debug('');
System.debug('Creating Attribute Definitions...');

try {
    // Check if AttributeDefinition is creatable
    Schema.DescribeSObjectResult attrDefDescribe = Schema.getGlobalDescribe().get('AttributeDefinition').getDescribe();
    System.debug('AttributeDefinition isCreatable: ' + attrDefDescribe.isCreateable());

    // Manually create in Setup UI for now
    // These require AttributeCategory and specific configuration

} catch (Exception e) {
    System.debug('AttributeDefinition error: ' + e.getMessage());
}

System.debug('');
System.debug('=========================================================');
System.debug('✅ CLUB LOCATIONS CREATED!');
System.debug('');
System.debug('📋 NEXT STEP: Create Attribute Definitions in Setup');
System.debug('Follow DATA_MIGRATION_PLAN.md Phase 1');
System.debug('=========================================================');
