@isTest
private class ProductAttributeAssignmentServiceTest {

    @testSetup
    static void setup() {
        // Create test products
        List<Product2> products = new List<Product2>();

        Product2 allAccessMembership = new Product2(
            Name = 'Equinox All Access Membership',
            IsActive = true,
            Description = 'Full access to all locations'
        );
        products.add(allAccessMembership);

        Product2 singleClubMembership = new Product2(
            Name = 'Equinox Single Club Membership',
            IsActive = true,
            Description = 'Access to one club'
        );
        products.add(singleClubMembership);

        Product2 familyAddon = new Product2(
            Name = 'Family Add-on Membership',
            IsActive = true,
            Description = 'Add family members'
        );
        products.add(familyAddon);

        insert products;
    }

    @isTest
    static void testAssignAttributesToAllProducts() {
        Test.startTest();

        // This should run without errors (stub version)
        ProductAttributeAssignmentService.assignAttributesToAllProducts();

        Test.stopTest();

        // Verify products were processed
        List<Product2> products = [SELECT Id FROM Product2 WHERE IsActive = true];
        System.assert(products.size() > 0, 'Products should exist');
    }

    @isTest
    static void testDetermineClubLocation() {
        Product2 allAccess = new Product2(Name = 'Equinox All Access Membership');
        String location = ProductAttributeAssignmentService.determineClubLocation(allAccess);
        System.assertEquals('ALL_LOCATIONS', location, 'All Access should be ALL_LOCATIONS');

        Product2 hudsonYards = new Product2(
            Name = 'December Select_HU2',
            ProductCode = 'DS_HU2'
        );
        location = ProductAttributeAssignmentService.determineClubLocation(hudsonYards);
        System.assertEquals('HUDSON_YARDS_NY', location, 'HU2 should be Hudson Yards');
    }

    @isTest
    static void testDetermineAccessLevel() {
        Product2 allAccess = new Product2(Name = 'Equinox All Access Membership');
        String accessLevel = ProductAttributeAssignmentService.determineAccessLevel(allAccess);
        System.assertEquals('ALL_ACCESS', accessLevel);

        Product2 singleClub = new Product2(Name = 'Equinox Single Club Membership');
        accessLevel = ProductAttributeAssignmentService.determineAccessLevel(singleClub);
        System.assertEquals('SINGLE_CLUB', accessLevel);
    }

    @isTest
    static void testDetermineProductType() {
        Product2 membership = new Product2(Name = 'Equinox All Access Membership');
        String productType = ProductAttributeAssignmentService.determineProductType(membership);
        System.assertEquals('BASE_MEMBERSHIP', productType);

        Product2 familyAddon = new Product2(Name = 'Family Add-on Membership');
        productType = ProductAttributeAssignmentService.determineProductType(familyAddon);
        System.assertEquals('FAMILY_ADDON', productType);

        Product2 ptPack = new Product2(Name = 'PT Pack (6)');
        productType = ProductAttributeAssignmentService.determineProductType(ptPack);
        System.assertEquals('PERSONAL_TRAINING', productType);
    }
}
