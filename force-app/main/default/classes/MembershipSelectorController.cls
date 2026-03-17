/**
 * Controller for the membershipSelector LWC component
 * Provides methods to query products by location and attributes
 *
 * NOTE: This is a simplified version for initial deployment
 * After creating Attribute Definitions in Setup, you can enhance this
 * to use attribute-based filtering
 */
public with sharing class MembershipSelectorController {

    /**
     * Get all active club locations
     */
    @AuraEnabled(cacheable=true)
    public static List<Club_Location__c> getClubLocations() {
        return [
            SELECT Id, Name, Location_Code__c, City__c, State__c, Region__c,
                   Membership_Tier__c, Monthly_Base_Price__c, Annual_Base_Price__c
            FROM Club_Location__c
            ORDER BY Name
        ];
    }

    /**
     * Get products filtered by location and product type
     * Simplified version - returns all active products
     * TODO: Enhance with attribute-based filtering after AttributeDefinitions are created
     */
    @AuraEnabled(cacheable=true)
    public static List<ProductWrapper> getProductsByLocation(String locationCode, String productType) {
        List<ProductWrapper> results = new List<ProductWrapper>();

        try {
            // Simplified query - get all active products for now
            List<Product2> products = [
                SELECT Id, Name, Description, ProductCode
                FROM Product2
                WHERE IsActive = true
                AND (Name LIKE '%Membership%' OR Name LIKE '%Equinox%')
                LIMIT 50
            ];

            // Get pricing from PricebookEntry
            Set<Id> productIds = new Map<Id, Product2>(products).keySet();

            List<PricebookEntry> pricebookEntries = [
                SELECT Id, Product2Id, UnitPrice
                FROM PricebookEntry
                WHERE Product2Id IN :productIds
                AND IsActive = true
                AND Pricebook2.IsStandard = true
            ];

            Map<Id, Decimal> priceMap = new Map<Id, Decimal>();
            for (PricebookEntry pbe : pricebookEntries) {
                if (!priceMap.containsKey(pbe.Product2Id)) {
                    priceMap.put(pbe.Product2Id, pbe.UnitPrice);
                }
            }

            // Build result wrappers
            for (Product2 product : products) {
                ProductWrapper wrapper = new ProductWrapper();
                wrapper.Id = product.Id;
                wrapper.Name = product.Name;
                wrapper.Description = product.Description;
                wrapper.ProductCode = product.ProductCode;
                wrapper.Price = priceMap.get(product.Id);
                results.add(wrapper);
            }

        } catch (Exception e) {
            throw new AuraHandledException('Error loading products: ' + e.getMessage());
        }

        return results;
    }

    /**
     * Calculate price for selected products
     * Simplified version - sums pricebook prices
     */
    @AuraEnabled
    public static PricingResult getProductPrice(
        Id productId,
        String locationCode,
        String billingFrequency,
        List<Id> addOnProductIds
    ) {
        PricingResult result = new PricingResult();

        try {
            Decimal totalPrice = 0;

            // Get base membership price
            List<PricebookEntry> basePrice = [
                SELECT UnitPrice
                FROM PricebookEntry
                WHERE Product2Id = :productId
                AND IsActive = true
                AND Pricebook2.IsStandard = true
                LIMIT 1
            ];

            if (!basePrice.isEmpty()) {
                totalPrice += basePrice[0].UnitPrice;
            }

            // Get add-on prices
            if (addOnProductIds != null && !addOnProductIds.isEmpty()) {
                List<PricebookEntry> addOnPrices = [
                    SELECT UnitPrice
                    FROM PricebookEntry
                    WHERE Product2Id IN :addOnProductIds
                    AND IsActive = true
                    AND Pricebook2.IsStandard = true
                ];

                for (PricebookEntry pbe : addOnPrices) {
                    totalPrice += pbe.UnitPrice;
                }
            }

            // Adjust for billing frequency (annual discount)
            if (billingFrequency == 'ANNUAL') {
                totalPrice = totalPrice * 10; // Approx 17% discount
            }

            result.totalPrice = totalPrice;
            result.success = true;

        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            throw new AuraHandledException('Error calculating price: ' + e.getMessage());
        }

        return result;
    }

    // ==================== WRAPPER CLASSES ====================

    public class ProductWrapper {
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public String Name { get; set; }
        @AuraEnabled public String Description { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public Decimal Price { get; set; }
    }

    public class PricingResult {
        @AuraEnabled public Decimal totalPrice { get; set; }
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String errorMessage { get; set; }
    }
}
