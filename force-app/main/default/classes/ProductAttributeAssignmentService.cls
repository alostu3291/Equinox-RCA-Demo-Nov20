/**
 * Service class to bulk-assign product attributes to existing Equinox products
 * This maps your existing products to the new attribute schema
 *
 * IMPORTANT: This is a STUB version for initial deployment
 * After creating Attribute Definitions in Setup:
 * 1. Create all 9 attribute definitions
 * 2. Update this class with correct field API names for ProductAttribute
 * 3. Run assignAttributesToAllProducts() method
 */
public with sharing class ProductAttributeAssignmentService {

    /**
     * Main method to assign attributes to all Equinox products
     * NOTE: Currently returns debug info only
     * Uncomment ProductAttribute creation after AttributeDefinitions exist
     */
    public static void assignAttributesToAllProducts() {
        // Get all active Equinox products
        List<Product2> products = [
            SELECT Id, Name, ProductCode, Description
            FROM Product2
            WHERE IsActive = true
            AND (Name LIKE '%Membership%'
                OR Name LIKE '%Equinox%'
                OR Name LIKE '%PT%'
                OR Name LIKE '%Training%'
                OR Name LIKE '%Family%'
                OR Name LIKE '%December%')
            ORDER BY Name
        ];

        System.debug('Found ' + products.size() + ' products to process');
        System.debug('');
        System.debug('===========================================================');
        System.debug('NEXT STEPS:');
        System.debug('1. Create Attribute Definitions in Setup (see DATA_MIGRATION_PLAN.md)');
        System.debug('2. Update this class with correct ProductAttribute field names');
        System.debug('3. Uncomment the attribute assignment logic');
        System.debug('4. Run this method again');
        System.debug('===========================================================');

        // Sample products
        for (Integer i = 0; i < Math.min(5, products.size()); i++) {
            System.debug('Product ' + (i+1) + ': ' + products[i].Name);
        }
    }

    /**
     * Determine club location based on product name/code
     */
    public static String determineClubLocation(Product2 product) {
        String name = product.Name.toLowerCase();
        String code = (product.ProductCode != null) ? product.ProductCode.toLowerCase() : '';

        // December promotions - extract location from product code
        if (name.contains('december select')) {
            if (code.contains('hu') || name.contains('hudson')) return 'HUDSON_YARDS_NY';
            if (code.contains('kb') || name.contains('kips bay')) return 'KIPS_BAY_NY';
            if (code.contains('blw') || name.contains('brookline')) return 'BROOKLINE_MA';
            if (code.contains('sj') || name.contains('san jose')) return 'SAN_JOSE_CA';
            if (name.contains('chicago')) return 'CHICAGO_IL';
        }

        // Single club memberships
        if (name.contains('single club')) {
            return 'USER_SELECTED';
        }

        // All access memberships
        if (name.contains('all access') || name.contains('regional')) {
            return 'ALL_LOCATIONS';
        }

        return 'ALL_LOCATIONS';
    }

    /**
     * Determine access level
     */
    public static String determineAccessLevel(Product2 product) {
        String name = product.Name.toLowerCase();

        if (name.contains('all access')) return 'ALL_ACCESS';
        if (name.contains('single club')) return 'SINGLE_CLUB';
        if (name.contains('regional')) return 'REGIONAL';
        if (name.contains('family')) return 'INHERITS_FROM_BASE';

        return null;
    }

    /**
     * Determine product type
     */
    public static String determineProductType(Product2 product) {
        String name = product.Name.toLowerCase();

        if (name.contains('family add-on')) return 'FAMILY_ADDON';
        if (name.contains('trial')) return 'TRIAL_MEMBERSHIP';
        if (name.contains('pt pack') || name.contains('personal training')) return 'PERSONAL_TRAINING';
        if (name.contains('app') || name.contains('digital')) return 'DIGITAL_SERVICE';
        if (name.contains('membership') && !name.contains('family')) return 'BASE_MEMBERSHIP';

        return 'BASE_MEMBERSHIP';
    }
}
