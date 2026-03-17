/**
 * Service to create and manage RCA amendments for freeze periods
 *
 * Uses RCA API to amend Assets directly, which automatically:
 * - Creates adjustment OrderItems
 * - Adjusts pricing/billing
 * - Updates asset status
 */
public with sharing class FreezeAmendmentService {

    public class AmendmentResult {
        public Boolean success;
        public String amendmentId;
        public String errorMessage;
        public Id assetId;
    }

    /**
     * Create amendment on Asset for freeze period
     * RCA API will automatically handle OrderItem adjustments and billing
     */
    public static AmendmentResult createFreezeAmendment(FreezeRequest__c freezeRequest) {
        AmendmentResult result = new AmendmentResult();

        try {
            // Get the Asset
            Asset asset = getAsset(freezeRequest.Asset__c);
            if (asset == null) {
                result.success = false;
                result.errorMessage = 'Asset not found';
                return result;
            }

            result.assetId = asset.Id;

            // Build Asset Lifecycle Management API request
            Map<String, Object> requestBody = buildAssetAmendmentRequest(
                asset,
                freezeRequest
            );

            // Add assetId to request (will be extracted for URL by API call method)
            requestBody.put('assetId', asset.Id);

            // Call Asset Lifecycle Management API
            String responseBody = callRCAAmendmentAPI(requestBody);

            // Parse response
            Map<String, Object> response = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            Boolean success = (Boolean) response.get('success');

            if (success) {
                result.success = true;
                result.amendmentId = String.valueOf(response.get('amendmentId'));

                // Update freeze request with amendment ID
                update new FreezeRequest__c(
                    Id = freezeRequest.Id,
                    Amendment_ID__c = result.amendmentId
                );

                System.debug('✅ Asset amendment created: ' + result.amendmentId);
            } else {
                result.success = false;
                result.errorMessage = String.valueOf(response.get('error'));
            }

        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            System.debug('Error creating freeze amendment: ' + e.getMessage());
        }

        return result;
    }

    /**
     * End freeze amendment early (restore asset to active state)
     * RCA API will automatically handle the restoration
     */
    public static AmendmentResult endFreezeAmendment(FreezeRequest__c freezeRequest, Date endDate) {
        AmendmentResult result = new AmendmentResult();

        try {
            // Get the Asset
            Asset asset = getAsset(freezeRequest.Asset__c);
            if (asset == null) {
                result.success = false;
                result.errorMessage = 'Asset not found';
                return result;
            }

            result.assetId = asset.Id;

            // Build Asset Lifecycle Management API request to end freeze
            Map<String, Object> requestBody = buildEndFreezeAmendmentRequest(
                asset,
                freezeRequest,
                endDate
            );

            // Add assetId to request (will be extracted for URL by API call method)
            requestBody.put('assetId', asset.Id);

            // Call Asset Lifecycle Management API
            String responseBody = callRCAAmendmentAPI(requestBody);

            // Parse response
            Map<String, Object> response = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            Boolean success = (Boolean) response.get('success');

            if (success) {
                result.success = true;
                result.amendmentId = String.valueOf(response.get('amendmentId'));
                System.debug('✅ Freeze ended, asset restored: ' + result.amendmentId);
            } else {
                result.success = false;
                result.errorMessage = String.valueOf(response.get('error'));
            }

        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            System.debug('Error ending freeze amendment: ' + e.getMessage());
        }

        return result;
    }

    /**
     * Query Asset with related data
     */
    private static Asset getAsset(Id assetId) {
        List<Asset> assets = [
            SELECT Id, Name, AccountId, Product2Id, Status, Freeze_Status__c,
                   InstallDate, PurchaseDate, Quantity
            FROM Asset
            WHERE Id = :assetId
            LIMIT 1
        ];

        return assets.isEmpty() ? null : assets[0];
    }

    /**
     * Build Asset Lifecycle Management API request for freeze
     * Uses the Change Asset endpoint to create new asset state periods with quantity=0
     */
    private static Map<String, Object> buildAssetAmendmentRequest(
        Asset asset,
        FreezeRequest__c freezeRequest
    ) {
        Map<String, Object> request = new Map<String, Object>();

        // Calculate freeze fee or zero amount
        Decimal freezeAmount = shouldApplyFreezeFee(asset) ? getFreezeFeeAmount(asset) : 0;
        Decimal freezeMRR = freezeAmount > 0 ? freezeAmount : 0;

        // Asset State Periods - single period with quantity=0 for freeze duration
        List<Map<String, Object>> assetStatePeriods = new List<Map<String, Object>>();
        Map<String, Object> freezePeriod = new Map<String, Object>();
        freezePeriod.put('startDate', formatDateTime(freezeRequest.Requested_Start_Date__c));
        freezePeriod.put('endDate', formatDateTime(freezeRequest.Requested_End_Date__c));
        freezePeriod.put('quantity', 0.0); // Zero quantity during freeze
        freezePeriod.put('mrr', freezeMRR);
        freezePeriod.put('amount', freezeAmount);
        assetStatePeriods.add(freezePeriod);

        request.put('assetStatePeriods', assetStatePeriods);

        // Asset Action - describes what changed
        Map<String, Object> assetAction = new Map<String, Object>();
        assetAction.put('category', 'Membership Freeze');
        assetAction.put('actionDate', formatDateTime(Date.today()));
        assetAction.put('quantityChange', -asset.Quantity); // Reduce to zero
        assetAction.put('mrrChange', -freezeMRR);
        assetAction.put('amount', -freezeAmount);
        request.put('assetAction', assetAction);

        // Asset Action Sources - links to the freeze request
        List<Map<String, Object>> assetActionSources = new List<Map<String, Object>>();
        Map<String, Object> actionSource = new Map<String, Object>();
        actionSource.put('transactionDate', formatDateTime(Date.today()));
        actionSource.put('startDate', formatDateTime(freezeRequest.Requested_Start_Date__c));
        actionSource.put('endDate', formatDateTime(freezeRequest.Requested_End_Date__c));
        actionSource.put('quantity', -asset.Quantity);
        actionSource.put('productAmount', -freezeAmount);
        actionSource.put('referenceEntityItem', freezeRequest.Id); // Link to FreezeRequest
        assetActionSources.add(actionSource);

        request.put('assetActionSources', assetActionSources);

        return request;
    }

    /**
     * Build Asset Lifecycle Management API request to end freeze and restore asset
     * Creates new asset state period with original quantity restored
     */
    private static Map<String, Object> buildEndFreezeAmendmentRequest(
        Asset asset,
        FreezeRequest__c freezeRequest,
        Date restoreDate
    ) {
        Map<String, Object> request = new Map<String, Object>();

        Decimal originalQuantity = asset.Quantity != null ? asset.Quantity : 1;
        Decimal originalMRR = calculateMRR(asset);
        Decimal originalAmount = calculateAmount(asset, restoreDate);

        // Asset State Periods - restore quantity from restore date forward
        List<Map<String, Object>> assetStatePeriods = new List<Map<String, Object>>();
        Map<String, Object> restorePeriod = new Map<String, Object>();
        restorePeriod.put('startDate', formatDateTime(restoreDate));
        restorePeriod.put('endDate', formatDateTime(freezeRequest.Requested_End_Date__c));
        restorePeriod.put('quantity', originalQuantity);
        restorePeriod.put('mrr', originalMRR);
        restorePeriod.put('amount', originalAmount);
        assetStatePeriods.add(restorePeriod);

        request.put('assetStatePeriods', assetStatePeriods);

        // Asset Action - describes restoration
        Map<String, Object> assetAction = new Map<String, Object>();
        assetAction.put('category', 'Membership Freeze Ended');
        assetAction.put('actionDate', formatDateTime(restoreDate));
        assetAction.put('quantityChange', originalQuantity); // Restore quantity
        assetAction.put('mrrChange', originalMRR);
        assetAction.put('amount', originalAmount);
        request.put('assetAction', assetAction);

        // Asset Action Sources
        List<Map<String, Object>> assetActionSources = new List<Map<String, Object>>();
        Map<String, Object> actionSource = new Map<String, Object>();
        actionSource.put('transactionDate', formatDateTime(restoreDate));
        actionSource.put('startDate', formatDateTime(restoreDate));
        actionSource.put('endDate', formatDateTime(freezeRequest.Requested_End_Date__c));
        actionSource.put('quantity', originalQuantity);
        actionSource.put('productAmount', originalAmount);
        actionSource.put('referenceEntityItem', freezeRequest.Id);
        assetActionSources.add(actionSource);

        request.put('assetActionSources', assetActionSources);

        return request;
    }

    /**
     * Format date for API (ISO 8601 with timezone)
     */
    private static String formatDateTime(Date d) {
        Datetime dt = Datetime.newInstance(d, Time.newInstance(9, 0, 0, 0));
        return dt.format('yyyy-MM-dd\'T\'HH:mm:ssXXX');
    }

    /**
     * Calculate MRR from asset
     */
    private static Decimal calculateMRR(Asset asset) {
        // This would come from asset pricing - placeholder for now
        return 100.00; // Replace with actual MRR calculation
    }

    /**
     * Calculate amount for period
     */
    private static Decimal calculateAmount(Asset asset, Date fromDate) {
        // Calculate based on asset pricing and period
        return 100.00; // Replace with actual amount calculation
    }

    /**
     * Determine if freeze fee should be applied based on product config
     */
    private static Boolean shouldApplyFreezeFee(Asset asset) {
        // Query product to check if it has a freeze fee setting
        Product2 product = [
            SELECT Id, Freeze_Fee_Amount__c, Apply_Freeze_Fee__c
            FROM Product2
            WHERE Id = :asset.Product2Id
            LIMIT 1
        ];

        return product.Apply_Freeze_Fee__c == true && product.Freeze_Fee_Amount__c != null;
    }

    /**
     * Get freeze fee amount from product configuration
     */
    private static Decimal getFreezeFeeAmount(Asset asset) {
        Product2 product = [
            SELECT Freeze_Fee_Amount__c
            FROM Product2
            WHERE Id = :asset.Product2Id
            LIMIT 1
        ];

        return product.Freeze_Fee_Amount__c != null ? product.Freeze_Fee_Amount__c : 0;
    }

    /**
     * Call Asset Lifecycle Management API to change asset
     * Uses /asset-management/assets/{assetId}/actions/change endpoint
     */
    private static String callRCAAmendmentAPI(Map<String, Object> requestBody) {
        // Get assetId from the freeze request context
        Id assetId = (Id) requestBody.remove('assetId'); // Remove from body, use in URL

        // Asset Lifecycle Management API endpoint for changing assets
        String endpoint = 'callout:Salesforce_Same_Org/services/data/v60.0/asset-management/assets/'
                        + assetId + '/actions/change';

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(requestBody));

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() != 200 && res.getStatusCode() != 201) {
            throw new CalloutException('Asset Lifecycle Management API error: ' + res.getBody());
        }

        return res.getBody();
    }
}
