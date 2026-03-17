/**
 * Service to manage Asset freeze status throughout freeze lifecycle
 *
 * Freeze Status Flow:
 * None → Freeze_Pending → Frozen → None
 */
public with sharing class FreezeAssetLifecycleService {

    // Asset freeze status values
    public static final String STATUS_NONE = 'None';
    public static final String STATUS_FREEZE_PENDING = 'Freeze_Pending';
    public static final String STATUS_FROZEN = 'Frozen';
    public static final String STATUS_FREEZE_ENDING = 'Freeze_Ending';

    /**
     * Update asset freeze status based on freeze request lifecycle
     */
    public static void updateAssetStatus(Id assetId, String newStatus) {
        Asset asset = [SELECT Id, Freeze_Status__c FROM Asset WHERE Id = :assetId LIMIT 1];
        asset.Freeze_Status__c = newStatus;
        update asset;

        System.debug('Asset ' + assetId + ' freeze status updated to: ' + newStatus);
    }

    /**
     * Update asset with freeze metadata
     */
    public static void updateAssetFreezeMetadata(Id assetId, Id freezeRequestId, Boolean isActive) {
        Asset asset = [
            SELECT Id, Current_Freeze_Request__c, Total_Freeze_Days__c, Last_Freeze_End_Date__c
            FROM Asset
            WHERE Id = :assetId
            LIMIT 1
        ];

        if (isActive) {
            asset.Current_Freeze_Request__c = freezeRequestId;
        } else {
            asset.Current_Freeze_Request__c = null;
        }

        update asset;
    }

    /**
     * Scheduled job: Activate freezes that start today
     * Run daily at midnight
     */
    public static void activatePendingFreezes() {
        Date today = Date.today();

        // Find approved freezes that should start today
        List<FreezeRequest__c> freezesToActivate = [
            SELECT Id, Asset__c, Amendment_ID__c, Requested_Start_Date__c, Requested_End_Date__c
            FROM FreezeRequest__c
            WHERE Status__c = 'Approved'
            AND Requested_Start_Date__c = :today
        ];

        System.debug('Found ' + freezesToActivate.size() + ' freezes to activate');

        for (FreezeRequest__c freeze : freezesToActivate) {
            try {
                activateFreeze(freeze);
            } catch (Exception e) {
                System.debug('Error activating freeze ' + freeze.Id + ': ' + e.getMessage());
                // Log error but continue processing other freezes
            }
        }
    }

    /**
     * Activate a single freeze
     */
    public static void activateFreeze(FreezeRequest__c freeze) {
        // If amendment not yet created, create it now
        if (String.isBlank(freeze.Amendment_ID__c)) {
            FreezeAmendmentQuoteService.AmendmentResult amendmentResult =
                FreezeAmendmentQuoteService.createFreezeAmendmentQuote(freeze);

            if (!amendmentResult.success) {
                throw new FreezeException('Failed to create amendment Quote: ' + amendmentResult.error);
            }
        }

        // Update freeze request status
        freeze.Status__c = 'Active';
        freeze.Actual_Start_Date__c = Date.today();
        update freeze;

        // Update asset status
        updateAssetStatus(freeze.Asset__c, STATUS_FROZEN);
        updateAssetFreezeMetadata(freeze.Asset__c, freeze.Id, true);

        System.debug('Freeze activated: ' + freeze.Id);
    }

    /**
     * Scheduled job: End freezes that end today
     * Run daily at midnight
     */
    public static void endActiveFreezes() {
        Date today = Date.today();

        // Find active freezes that should end today
        List<FreezeRequest__c> freezesToEnd = [
            SELECT Id, Asset__c, Requested_End_Date__c, Actual_Start_Date__c
            FROM FreezeRequest__c
            WHERE Status__c = 'Active'
            AND Requested_End_Date__c = :today
        ];

        System.debug('Found ' + freezesToEnd.size() + ' freezes to end');

        for (FreezeRequest__c freeze : freezesToEnd) {
            try {
                endFreeze(freeze);
            } catch (Exception e) {
                System.debug('Error ending freeze ' + freeze.Id + ': ' + e.getMessage());
                // Log error but continue processing other freezes
            }
        }
    }

    /**
     * End a single freeze (restore membership)
     */
    public static void endFreeze(FreezeRequest__c freeze) {
        // End the amendment (restore quantity)
        FreezeAmendmentQuoteService.AmendmentResult amendmentResult =
            FreezeAmendmentQuoteService.createFreezeEndQuote(freeze);

        if (!amendmentResult.success) {
            throw new FreezeException('Failed to create freeze end Quote: ' + amendmentResult.error);
        }

        // Update freeze request status
        freeze.Status__c = 'Completed';
        freeze.Actual_End_Date__c = Date.today();
        update freeze;

        // Update asset status back to Active
        updateAssetStatus(freeze.Asset__c, STATUS_NONE);
        updateAssetFreezeMetadata(freeze.Asset__c, null, false);

        // Update asset last freeze end date
        Asset asset = [SELECT Id, Last_Freeze_End_Date__c FROM Asset WHERE Id = :freeze.Asset__c LIMIT 1];
        asset.Last_Freeze_End_Date__c = Date.today();
        update asset;

        System.debug('Freeze ended: ' + freeze.Id);
    }

    /**
     * Cancel an approved but not yet active freeze
     */
    public static void cancelFreeze(FreezeRequest__c freeze) {
        if (freeze.Status__c == 'Active') {
            throw new FreezeException('Cannot cancel an active freeze. Use end freeze instead.');
        }

        freeze.Status__c = 'Cancelled';
        update freeze;

        // Restore asset status if it was in pending
        Asset asset = [SELECT Id, Freeze_Status__c FROM Asset WHERE Id = :freeze.Asset__c LIMIT 1];
        if (asset.Freeze_Status__c == STATUS_FREEZE_PENDING) {
            updateAssetStatus(freeze.Asset__c, STATUS_NONE);
        }

        System.debug('Freeze cancelled: ' + freeze.Id);
    }

    /**
     * Calculate total freeze days for an asset
     */
    public static Integer calculateTotalFreezeDays(Id assetId) {
        List<FreezeRequest__c> completedFreezes = [
            SELECT Actual_Start_Date__c, Actual_End_Date__c
            FROM FreezeRequest__c
            WHERE Asset__c = :assetId
            AND Status__c = 'Completed'
            AND Actual_Start_Date__c != null
            AND Actual_End_Date__c != null
        ];

        Integer totalDays = 0;
        for (FreezeRequest__c freeze : completedFreezes) {
            totalDays += freeze.Actual_Start_Date__c.daysBetween(freeze.Actual_End_Date__c);
        }

        return totalDays;
    }

    /**
     * Get current active freeze for an asset
     */
    public static FreezeRequest__c getCurrentFreeze(Id assetId) {
        List<FreezeRequest__c> activeFreezes = [
            SELECT Id, Status__c, Requested_Start_Date__c, Requested_End_Date__c,
                   Actual_Start_Date__c, Actual_End_Date__c, Reason_Category__c
            FROM FreezeRequest__c
            WHERE Asset__c = :assetId
            AND Status__c = 'Active'
            ORDER BY Actual_Start_Date__c DESC
            LIMIT 1
        ];

        return activeFreezes.isEmpty() ? null : activeFreezes[0];
    }

    /**
     * Check if asset has pending freeze
     */
    public static Boolean hasPendingFreeze(Id assetId) {
        Integer count = [
            SELECT COUNT()
            FROM FreezeRequest__c
            WHERE Asset__c = :assetId
            AND Status__c IN ('Pending', 'Approved')
        ];

        return count > 0;
    }

    // Custom exception
    public class FreezeException extends Exception {}
}
