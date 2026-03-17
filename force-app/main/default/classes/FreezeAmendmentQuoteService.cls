/**
 * Service to create freeze amendment Quotes using standard Quote → Order flow
 *
 * This replaces direct API calls with DML-based Quote creation that flows through:
 * Quote → Order → Asset State Periods + Asset Actions
 *
 * Pattern:
 * 1. Create Quote for Account
 * 2. Create QuoteAction linking to Asset (Type = "Amend")
 * 3. Create QuoteLineItem with quantity change (0 for freeze period)
 * 4. Quote gets converted to Order → Asset updates with State Periods
 */
public without sharing class FreezeAmendmentQuoteService {

    public class AmendmentResult {
        public Boolean success;
        public String message;
        public Id quoteId;
        public Id quoteActionId;
        public Id quoteLineItemId;
        public String error;
    }

    /**
     * Create a freeze amendment Quote
     *
     * @param freezeRequest The approved freeze request
     * @return AmendmentResult with Quote details
     */
    public static AmendmentResult createFreezeAmendmentQuote(FreezeRequest__c freezeRequest) {
        AmendmentResult result = new AmendmentResult();

        try {
            // Get Asset with related data
            Asset asset = queryAssetForAmendment(freezeRequest.Asset__c);
            if (asset == null) {
                result.success = false;
                result.message = 'Asset not found';
                return result;
            }

            // Get or create Opportunity for Quote
            Id opportunityId = getOrCreateOpportunity(asset.AccountId, asset.Name);

            // Get primary Contact for the Account
            Contact primaryContact = getPrimaryContact(asset.AccountId);

            // 1. Create Quote
            Quote amendmentQuote = createAmendmentQuote(asset, opportunityId, freezeRequest, primaryContact);
            insert amendmentQuote;
            result.quoteId = amendmentQuote.Id;

            // 2. Create QuoteAction linking to Asset
            QuoteAction quoteAction = createQuoteAction(amendmentQuote.Id, asset.Id);
            insert quoteAction;
            result.quoteActionId = quoteAction.Id;

            // 3. Create QuoteLineItem for freeze START (quantity goes to 0)
            QuoteLineItem freezeStartLineItem = createFreezeQuoteLineItem(
                amendmentQuote.Id,
                asset,
                freezeRequest
            );
            freezeStartLineItem.QuoteActionId = quoteAction.Id; // Stitch QuoteAction to QuoteLineItem
            insert freezeStartLineItem;
            result.quoteLineItemId = freezeStartLineItem.Id;

            // 4. Create second QuoteAction for freeze END
            QuoteAction endQuoteAction = createQuoteAction(amendmentQuote.Id, asset.Id);
            insert endQuoteAction;

            // 5. Create QuoteLineItem for freeze END (quantity restored to 1)
            QuoteLineItem freezeEndLineItem = createRestoreQuoteLineItem(
                amendmentQuote.Id,
                asset,
                freezeRequest
            );
            freezeEndLineItem.QuoteActionId = endQuoteAction.Id; // Stitch to second QuoteAction
            insert freezeEndLineItem;

            // Update FreezeRequest with Quote reference
            freezeRequest.Amendment_ID__c = amendmentQuote.Id;
            update freezeRequest;

            // Reprice the Quote asynchronously (required for API call from user context)
            List<String> quoteIds = new List<String>{ amendmentQuote.Id };
            RepriceQuotesPST.repriceQuotesAsync(quoteIds);

            result.success = true;
            result.message = 'Freeze amendment Quote created successfully. ID: ' + amendmentQuote.Id + ' (Repricing in progress)';

            System.debug('Freeze amendment Quote created: ' + amendmentQuote.Id);
            System.debug('  Freeze Start QuoteAction: ' + quoteAction.Id);
            System.debug('  Freeze Start QuoteLineItem: ' + freezeStartLineItem.Id);
            System.debug('  Freeze End QuoteAction: ' + endQuoteAction.Id);
            System.debug('  Freeze End QuoteLineItem: ' + freezeEndLineItem.Id);
            System.debug('  Next step: Convert Quote to Order to create Asset State Periods');

        } catch (Exception e) {
            result.success = false;
            result.error = e.getMessage();
            result.message = 'Failed to create amendment Quote: ' + e.getMessage();
            System.debug('Error creating freeze amendment Quote: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
        }

        return result;
    }

    /**
     * Create amendment Quote for freeze end (restore to active)
     */
    public static AmendmentResult createFreezeEndQuote(FreezeRequest__c freezeRequest) {
        AmendmentResult result = new AmendmentResult();

        try {
            Asset asset = queryAssetForAmendment(freezeRequest.Asset__c);
            if (asset == null) {
                result.success = false;
                result.message = 'Asset not found';
                return result;
            }

            Id opportunityId = getOrCreateOpportunity(asset.AccountId, asset.Name);

            // Get primary Contact for the Account
            Contact primaryContact = getPrimaryContact(asset.AccountId);

            // Create Quote for freeze end
            Quote endQuote = createFreezeEndQuote(asset, opportunityId, freezeRequest, primaryContact);
            insert endQuote;
            result.quoteId = endQuote.Id;

            // Create QuoteAction
            QuoteAction quoteAction = createQuoteAction(endQuote.Id, asset.Id);
            insert quoteAction;
            result.quoteActionId = quoteAction.Id;

            // Create QuoteLineItem to restore quantity (linked to QuoteAction)
            QuoteLineItem quoteLineItem = createRestoreQuoteLineItem(
                endQuote.Id,
                asset,
                freezeRequest
            );
            quoteLineItem.QuoteActionId = quoteAction.Id; // Stitch QuoteAction to QuoteLineItem
            insert quoteLineItem;
            result.quoteLineItemId = quoteLineItem.Id;

            result.success = true;
            result.message = 'Freeze end Quote created: ' + endQuote.Id;

            System.debug('Freeze end Quote created: ' + endQuote.Id);

        } catch (Exception e) {
            result.success = false;
            result.error = e.getMessage();
            result.message = 'Failed to create freeze end Quote: ' + e.getMessage();
            System.debug('Error: ' + e.getMessage());
        }

        return result;
    }

    // ========================================================================
    // Private Helper Methods
    // ========================================================================

    /**
     * Query Asset with all needed data for amendment
     */
    private static Asset queryAssetForAmendment(Id assetId) {
        List<Asset> assets = [
            SELECT Id, Name, AccountId, Product2Id, Quantity, Status,
                   LifecycleStartDate, LifecycleEndDate,
                   Product2.Name,
                   Account.Name,
                   Account.BillingStreet, Account.BillingCity, Account.BillingState,
                   Account.BillingPostalCode, Account.BillingCountry,
                   Account.ShippingStreet, Account.ShippingCity, Account.ShippingState,
                   Account.ShippingPostalCode, Account.ShippingCountry
            FROM Asset
            WHERE Id = :assetId
            LIMIT 1
        ];
        return assets.isEmpty() ? null : assets[0];
    }

    /**
     * Get primary Contact for the Account
     */
    private static Contact getPrimaryContact(Id accountId) {
        List<Contact> contacts = [
            SELECT Id, Name, Email, Phone
            FROM Contact
            WHERE AccountId = :accountId
            ORDER BY CreatedDate ASC
            LIMIT 1
        ];
        return contacts.isEmpty() ? null : contacts[0];
    }

    /**
     * Get or create Opportunity for the Quote
     */
    private static Id getOrCreateOpportunity(Id accountId, String assetName) {
        // Check for existing open Opportunity
        List<Opportunity> existingOpps = [
            SELECT Id
            FROM Opportunity
            WHERE AccountId = :accountId
            AND IsClosed = false
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        if (!existingOpps.isEmpty()) {
            return existingOpps[0].Id;
        }

        // Create new Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Freeze Amendment - ' + assetName,
            AccountId = accountId,
            StageName = 'Qualification',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;
        return opp.Id;
    }

    /**
     * Create amendment Quote
     */
    private static Quote createAmendmentQuote(Asset asset, Id opportunityId, FreezeRequest__c freezeRequest, Contact primaryContact) {
        // Get standard pricebook
        Id standardPricebookId = [
            SELECT Id
            FROM Pricebook2
            WHERE IsStandard = true
            LIMIT 1
        ].Id;

        Quote quote = new Quote(
            Name = 'Freeze Amendment Quote - ' + asset.Account.Name,
            OpportunityId = opportunityId,
            QuoteAccountId = asset.AccountId, // Account for Quote field
            Pricebook2Id = standardPricebookId,
            Status = 'Draft',
            ExpirationDate = Date.today().addDays(30),
            StartDate = freezeRequest.Requested_Start_Date__c, // Set effective start date for freeze
            // Contact Information
            ContactId = primaryContact?.Id,
            Email = primaryContact?.Email,
            Phone = primaryContact?.Phone,
            // Bill To Information
            BillingName = asset.Account.Name,
            BillingStreet = asset.Account.BillingStreet,
            BillingCity = asset.Account.BillingCity,
            BillingState = asset.Account.BillingState,
            BillingPostalCode = asset.Account.BillingPostalCode,
            BillingCountry = asset.Account.BillingCountry,
            // Ship To Information
            ShippingName = asset.Account.Name,
            ShippingStreet = asset.Account.ShippingStreet,
            ShippingCity = asset.Account.ShippingCity,
            ShippingState = asset.Account.ShippingState,
            ShippingPostalCode = asset.Account.ShippingPostalCode,
            ShippingCountry = asset.Account.ShippingCountry
            // Note: AccountId is automatically populated from Opportunity.AccountId (read-only field)
        );
        return quote;
    }

    /**
     * Create freeze end Quote
     */
    private static Quote createFreezeEndQuote(Asset asset, Id opportunityId, FreezeRequest__c freezeRequest, Contact primaryContact) {
        // Get standard pricebook
        Id standardPricebookId = [
            SELECT Id
            FROM Pricebook2
            WHERE IsStandard = true
            LIMIT 1
        ].Id;

        Quote quote = new Quote(
            Name = 'Freeze End Quote - ' + asset.Account.Name,
            OpportunityId = opportunityId,
            QuoteAccountId = asset.AccountId, // Account for Quote field
            Pricebook2Id = standardPricebookId,
            Status = 'Draft',
            ExpirationDate = Date.today().addDays(30),
            StartDate = freezeRequest.Requested_End_Date__c, // Set effective start date for freeze end
            // Contact Information
            ContactId = primaryContact?.Id,
            Email = primaryContact?.Email,
            Phone = primaryContact?.Phone,
            // Bill To Information
            BillingName = asset.Account.Name,
            BillingStreet = asset.Account.BillingStreet,
            BillingCity = asset.Account.BillingCity,
            BillingState = asset.Account.BillingState,
            BillingPostalCode = asset.Account.BillingPostalCode,
            BillingCountry = asset.Account.BillingCountry,
            // Ship To Information
            ShippingName = asset.Account.Name,
            ShippingStreet = asset.Account.ShippingStreet,
            ShippingCity = asset.Account.ShippingCity,
            ShippingState = asset.Account.ShippingState,
            ShippingPostalCode = asset.Account.ShippingPostalCode,
            ShippingCountry = asset.Account.ShippingCountry
            // Note: AccountId is automatically populated from Opportunity.AccountId (read-only field)
        );
        return quote;
    }

    /**
     * Create QuoteAction linking Quote to Asset
     */
    private static QuoteAction createQuoteAction(Id quoteId, Id assetId) {
        QuoteAction action = new QuoteAction(
            QuoteId = quoteId,
            Type = 'Amend',
            SourceAssetId = assetId
        );
        return action;
    }

    /**
     * Create QuoteLineItem for freeze (quantity = 0)
     *
     * During freeze period, quantity goes to 0 to stop billing
     */
    private static QuoteLineItem createFreezeQuoteLineItem(
        Id quoteId,
        Asset asset,
        FreezeRequest__c freezeRequest
    ) {
        // Get PricebookEntry for the product with ProductSellingModel info
        Id pricebookEntryId = getPricebookEntryForProduct(asset.Product2Id);

        // Query PricebookEntry to get ProductSellingModel
        PricebookEntry pbe = [
            SELECT Id, ProductSellingModelId, ProductSellingModel.Name, ProductSellingModel.PricingTermUnit
            FROM PricebookEntry
            WHERE Id = :pricebookEntryId
            LIMIT 1
        ];

        // Calculate quantity change: negate current quantity for freeze period
        Decimal quantityChange = -(asset.Quantity != null ? asset.Quantity : 1);

        // For amendments, we need StartQuantity = current asset quantity
        Decimal currentQuantity = (asset.Quantity != null ? asset.Quantity : 1);

        QuoteLineItem lineItem = new QuoteLineItem(
            QuoteId = quoteId,
            Product2Id = asset.Product2Id,
            Quantity = quantityChange,
            StartQuantity = currentQuantity, // Current quantity before amendment
            UnitPrice = 0.00, // No charge during freeze
            ServiceDate = freezeRequest.Requested_Start_Date__c,
            StartDate = freezeRequest.Requested_Start_Date__c, // Freeze start date
            PricebookEntryId = pricebookEntryId
        );

        // Set subscription fields based on ProductSellingModel
        if (pbe.ProductSellingModelId != null && pbe.ProductSellingModel != null) {
            String psmName = pbe.ProductSellingModel.Name;
            String pricingTermUnit = pbe.ProductSellingModel.PricingTermUnit;

            System.debug('Freeze Start - PSM: ' + psmName + ', PricingTermUnit: ' + pricingTermUnit);

            // Term Monthly: Set billing frequency, period boundary, AND EndDate
            if (psmName == 'Term Monthly' || (psmName.contains('Term') && pricingTermUnit == 'Months')) {
                lineItem.BillingFrequency = 'Monthly';
                lineItem.PeriodBoundary = 'Anniversary';
                if (asset.LifecycleEndDate != null) {
                    lineItem.EndDate = asset.LifecycleEndDate.date(); // Set to original asset end date
                    System.debug('  → Term Monthly: EndDate = ' + lineItem.EndDate);
                }
            }
            // Term Annual: Set billing frequency, period boundary, AND EndDate
            else if (psmName == 'Term Annual' || (psmName.contains('Term') && pricingTermUnit == 'Annual')) {
                lineItem.BillingFrequency = 'Annual';
                lineItem.PeriodBoundary = 'Anniversary';
                if (asset.LifecycleEndDate != null) {
                    lineItem.EndDate = asset.LifecycleEndDate.date(); // Set to original asset end date
                    System.debug('  → Term Annual: EndDate = ' + lineItem.EndDate);
                }
            }
            // Evergreen Monthly: Set billing frequency and period boundary (NO EndDate)
            else if (psmName == 'Evergreen Monthly' || pricingTermUnit == 'Month') {
                lineItem.BillingFrequency = 'Monthly';
                lineItem.PeriodBoundary = 'Anniversary';
                System.debug('  → Evergreen Monthly: No EndDate');
            }
            // Evergreen Annual: Set billing frequency and period boundary (NO EndDate)
            else if (psmName == 'Evergreen Annual' || pricingTermUnit == 'Year') {
                lineItem.BillingFrequency = 'Annual';
                lineItem.PeriodBoundary = 'Anniversary';
                System.debug('  → Evergreen Annual: No EndDate');
            }
            // One-Time: No billing frequency or period boundary
            else if (psmName == 'One-Time') {
                System.debug('  → One-Time: No billing frequency or EndDate');
            }
        }

        return lineItem;
    }

    /**
     * Create QuoteLineItem to restore quantity after freeze
     */
    private static QuoteLineItem createRestoreQuoteLineItem(
        Id quoteId,
        Asset asset,
        FreezeRequest__c freezeRequest
    ) {
        // Get PricebookEntry for the product with ProductSellingModel info
        Id pricebookEntryId = getPricebookEntryForProduct(asset.Product2Id);

        // Query PricebookEntry to get ProductSellingModel
        PricebookEntry pbe = [
            SELECT Id, ProductSellingModelId, ProductSellingModel.Name, ProductSellingModel.PricingTermUnit
            FROM PricebookEntry
            WHERE Id = :pricebookEntryId
            LIMIT 1
        ];

        // Restore original quantity
        Decimal quantityChange = (asset.Quantity != null ? asset.Quantity : 1);

        QuoteLineItem lineItem = new QuoteLineItem(
            QuoteId = quoteId,
            Product2Id = asset.Product2Id,
            Quantity = quantityChange,
            StartQuantity = 0, // Starting from 0 (frozen state)
            ServiceDate = freezeRequest.Requested_End_Date__c,
            StartDate = freezeRequest.Requested_End_Date__c, // Freeze end date
            PricebookEntryId = pricebookEntryId
        );

        // Set subscription fields based on ProductSellingModel
        if (pbe.ProductSellingModelId != null && pbe.ProductSellingModel != null) {
            String psmName = pbe.ProductSellingModel.Name;
            String pricingTermUnit = pbe.ProductSellingModel.PricingTermUnit;

            System.debug('Freeze End - PSM: ' + psmName + ', PricingTermUnit: ' + pricingTermUnit);

            // Term Monthly: Set billing frequency, period boundary, AND EndDate
            if (psmName == 'Term Monthly' || (psmName.contains('Term') && pricingTermUnit == 'Months')) {
                lineItem.BillingFrequency = 'Monthly';
                lineItem.PeriodBoundary = 'Anniversary';
                if (asset.LifecycleEndDate != null) {
                    lineItem.EndDate = asset.LifecycleEndDate.date(); // Set to original asset end date
                    System.debug('  → Term Monthly: EndDate = ' + lineItem.EndDate);
                }
            }
            // Term Annual: Set billing frequency, period boundary, AND EndDate
            else if (psmName == 'Term Annual' || (psmName.contains('Term') && pricingTermUnit == 'Annual')) {
                lineItem.BillingFrequency = 'Annual';
                lineItem.PeriodBoundary = 'Anniversary';
                if (asset.LifecycleEndDate != null) {
                    lineItem.EndDate = asset.LifecycleEndDate.date(); // Set to original asset end date
                    System.debug('  → Term Annual: EndDate = ' + lineItem.EndDate);
                }
            }
            // Evergreen Monthly: Set billing frequency and period boundary (NO EndDate)
            else if (psmName == 'Evergreen Monthly' || pricingTermUnit == 'Month') {
                lineItem.BillingFrequency = 'Monthly';
                lineItem.PeriodBoundary = 'Anniversary';
                System.debug('  → Evergreen Monthly: No EndDate');
            }
            // Evergreen Annual: Set billing frequency and period boundary (NO EndDate)
            else if (psmName == 'Evergreen Annual' || pricingTermUnit == 'Year') {
                lineItem.BillingFrequency = 'Annual';
                lineItem.PeriodBoundary = 'Anniversary';
                System.debug('  → Evergreen Annual: No EndDate');
            }
            // One-Time: No billing frequency or period boundary
            else if (psmName == 'One-Time') {
                System.debug('  → One-Time: No billing frequency or EndDate');
            }
        }

        return lineItem;
    }

    /**
     * Get PricebookEntry for Product
     */
    private static Id getPricebookEntryForProduct(Id productId) {
        // Get standard pricebook
        Id standardPricebookId = [
            SELECT Id
            FROM Pricebook2
            WHERE IsStandard = true
            LIMIT 1
        ].Id;

        // Query or create PricebookEntry
        List<PricebookEntry> entries = [
            SELECT Id
            FROM PricebookEntry
            WHERE Product2Id = :productId
            AND Pricebook2Id = :standardPricebookId
            AND IsActive = true
            LIMIT 1
        ];

        if (!entries.isEmpty()) {
            return entries[0].Id;
        }

        // Create PricebookEntry if it doesn't exist
        PricebookEntry entry = new PricebookEntry(
            Product2Id = productId,
            Pricebook2Id = standardPricebookId,
            UnitPrice = 0,
            IsActive = true
        );
        insert entry;
        return entry.Id;
    }

    /**
     * Convert Quote to Order (to trigger Asset State Period creation)
     *
     * This would typically be called after Quote approval or automatically
     */
    public static void convertQuoteToOrder(Id quoteId) {
        // This would use the standard Quote → Order conversion
        // Implementation depends on org's Quote-to-Order process
        System.debug('Quote ready for conversion to Order: ' + quoteId);
        System.debug('Next: Use standard Quote → Order flow to create Asset State Periods');
    }
}
