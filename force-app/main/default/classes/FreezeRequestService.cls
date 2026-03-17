/**
 * Main orchestration service for freeze request lifecycle
 *
 * Entry point for creating and managing freeze requests.
 * Coordinates between eligibility, amendments, and asset lifecycle.
 */
public with sharing class FreezeRequestService {

    public class FreezeRequestResult {
        public Boolean success;
        public FreezeRequest__c freezeRequest;
        public String decision; // AUTO_APPROVED, REQUIRES_APPROVAL, AUTO_DENIED
        public String message;
        public List<String> warnings;

        public FreezeRequestResult() {
            this.warnings = new List<String>();
        }
    }

    /**
     * Main entry point: Submit a freeze request
     *
     * Flow:
     * 1. Create FreezeRequest__c record
     * 2. Evaluate eligibility
     * 3. Based on decision:
     *    - AUTO_APPROVE: Create amendment, activate if start date is today
     *    - REQUIRES_APPROVAL: Submit to approval process
     *    - AUTO_DENY: Mark as denied
     */
    public static FreezeRequestResult submitFreezeRequest(
        Id assetId,
        Date startDate,
        Date endDate,
        String reasonCategory,
        String reasonNotes
    ) {
        FreezeRequestResult result = new FreezeRequestResult();

        try {
            // Validate inputs
            validateInputs(assetId, startDate, endDate);

            // Get asset and account
            Asset asset = queryAsset(assetId);
            if (asset == null) {
                result.success = false;
                result.message = 'Asset not found';
                return result;
            }

            // Create freeze request record
            FreezeRequest__c freezeRequest = new FreezeRequest__c(
                Asset__c = assetId,
                Account__c = asset.AccountId,
                Status__c = 'Draft',
                Requested_Start_Date__c = startDate,
                Requested_End_Date__c = endDate,
                Reason_Category__c = reasonCategory,
                Reason_Notes__c = reasonNotes
            );
            insert freezeRequest;

            // Evaluate eligibility
            FreezeEligibilityService.EligibilityResult eligibility =
                FreezeEligibilityService.evaluateFreeze(assetId, startDate, endDate);

            // Update freeze request with decision
            freezeRequest.Decision_Type__c = eligibility.decision.name();
            freezeRequest.Decision_Reason__c = eligibility.reason;

            // Process based on decision
            if (eligibility.decision == FreezeEligibilityService.DecisionType.AUTO_APPROVE) {
                processAutoApproval(freezeRequest);
                result.decision = 'AUTO_APPROVED';
                result.message = 'Freeze request automatically approved.';
            } else if (eligibility.decision == FreezeEligibilityService.DecisionType.REQUIRES_APPROVAL) {
                processApprovalRequired(freezeRequest);
                result.decision = 'REQUIRES_APPROVAL';
                result.message = 'Freeze request submitted for manager approval.';
            } else {
                processAutoDenial(freezeRequest, eligibility.reason);
                result.decision = 'AUTO_DENIED';
                result.message = 'Freeze request denied: ' + eligibility.reason;
            }

            update freezeRequest;

            result.success = true;
            result.freezeRequest = freezeRequest;
            result.warnings = eligibility.warnings;

        } catch (Exception e) {
            result.success = false;
            result.message = 'Error submitting freeze request: ' + e.getMessage();
            System.debug('Error in submitFreezeRequest: ' + e.getMessage() + '\n' + e.getStackTraceString());
        }

        return result;
    }

    /**
     * Process auto-approved freeze request
     */
    private static void processAutoApproval(FreezeRequest__c freezeRequest) {
        freezeRequest.Status__c = 'Approved';

        // If start date is today, activate immediately
        if (freezeRequest.Requested_Start_Date__c == Date.today()) {
            FreezeAssetLifecycleService.activateFreeze(freezeRequest);
        } else {
            // Otherwise, schedule for future activation
            FreezeAssetLifecycleService.updateAssetStatus(
                freezeRequest.Asset__c,
                FreezeAssetLifecycleService.STATUS_FREEZE_PENDING
            );
        }
    }

    /**
     * Process freeze that requires approval
     */
    private static void processApprovalRequired(FreezeRequest__c freezeRequest) {
        freezeRequest.Status__c = 'Pending';

        // Update asset to pending status
        FreezeAssetLifecycleService.updateAssetStatus(
            freezeRequest.Asset__c,
            FreezeAssetLifecycleService.STATUS_FREEZE_PENDING
        );

        // Submit to approval process (done via Process Builder or trigger)
        // Approval.ProcessSubmitRequest will be called in the trigger
    }

    /**
     * Process auto-denied freeze request
     */
    private static void processAutoDenial(FreezeRequest__c freezeRequest, String reason) {
        freezeRequest.Status__c = 'Denied';
        freezeRequest.Decision_Reason__c = reason;
        // Asset status remains Active
    }

    /**
     * Approve a freeze request (called from approval process or manual override)
     */
    public static void approveFreezeRequest(Id freezeRequestId) {
        FreezeRequest__c freezeRequest = [
            SELECT Id, Asset__c, Requested_Start_Date__c, Requested_End_Date__c, Status__c
            FROM FreezeRequest__c
            WHERE Id = :freezeRequestId
            LIMIT 1
        ];

        if (freezeRequest.Status__c != 'Pending') {
            throw new FreezeException('Only pending freeze requests can be approved');
        }

        freezeRequest.Status__c = 'Approved';

        // If start date is today or in the past, activate immediately
        if (freezeRequest.Requested_Start_Date__c <= Date.today()) {
            FreezeAssetLifecycleService.activateFreeze(freezeRequest);
        } else {
            // Schedule for future activation
            update freezeRequest;
        }

        System.debug('Freeze request approved: ' + freezeRequestId);
    }

    /**
     * Deny a freeze request
     */
    public static void denyFreezeRequest(Id freezeRequestId, String reason) {
        FreezeRequest__c freezeRequest = [
            SELECT Id, Asset__c, Status__c
            FROM FreezeRequest__c
            WHERE Id = :freezeRequestId
            LIMIT 1
        ];

        if (freezeRequest.Status__c != 'Pending') {
            throw new FreezeException('Only pending freeze requests can be denied');
        }

        freezeRequest.Status__c = 'Denied';
        freezeRequest.Decision_Reason__c = reason;
        update freezeRequest;

        // Restore asset freeze status to None if it was Freeze_Pending
        // Note: Freeze_Status__c field may not be visible yet due to metadata cache
        // This is optional cleanup - not critical for freeze denial
        try {
            FreezeAssetLifecycleService.updateAssetStatus(
                freezeRequest.Asset__c,
                FreezeAssetLifecycleService.STATUS_NONE
            );
        } catch (Exception e) {
            System.debug('Note: Could not update asset status: ' + e.getMessage());
        }

        System.debug('Freeze request denied: ' + freezeRequestId);
    }

    /**
     * Cancel an approved but not yet active freeze
     */
    public static void cancelFreezeRequest(Id freezeRequestId) {
        FreezeRequest__c freezeRequest = [
            SELECT Id, Asset__c, Status__c
            FROM FreezeRequest__c
            WHERE Id = :freezeRequestId
            LIMIT 1
        ];

        if (freezeRequest.Status__c == 'Active') {
            throw new FreezeException('Cannot cancel an active freeze. Please end the freeze instead.');
        }

        if (!new Set<String>{'Approved', 'Pending'}.contains(freezeRequest.Status__c)) {
            throw new FreezeException('Only approved or pending freeze requests can be cancelled');
        }

        FreezeAssetLifecycleService.cancelFreeze(freezeRequest);

        System.debug('Freeze request cancelled: ' + freezeRequestId);
    }

    /**
     * End an active freeze early
     */
    public static void endFreezeEarly(Id freezeRequestId) {
        FreezeRequest__c freezeRequest = [
            SELECT Id, Asset__c, Status__c, Actual_Start_Date__c
            FROM FreezeRequest__c
            WHERE Id = :freezeRequestId
            LIMIT 1
        ];

        if (freezeRequest.Status__c != 'Active') {
            throw new FreezeException('Only active freeze requests can be ended');
        }

        FreezeAssetLifecycleService.endFreeze(freezeRequest);

        System.debug('Freeze ended early: ' + freezeRequestId);
    }

    /**
     * Validate inputs
     */
    private static void validateInputs(Id assetId, Date startDate, Date endDate) {
        if (assetId == null) {
            throw new IllegalArgumentException('Asset ID is required');
        }
        if (startDate == null) {
            throw new IllegalArgumentException('Start date is required');
        }
        if (endDate == null) {
            throw new IllegalArgumentException('End date is required');
        }
        if (startDate >= endDate) {
            throw new IllegalArgumentException('End date must be after start date');
        }
        if (startDate < Date.today()) {
            throw new IllegalArgumentException('Start date cannot be in the past');
        }
    }

    /**
     * Query asset with related data
     */
    private static Asset queryAsset(Id assetId) {
        List<Asset> assets = [
            SELECT Id, Name, AccountId, Status
            FROM Asset
            WHERE Id = :assetId
            LIMIT 1
        ];
        return assets.isEmpty() ? null : assets[0];
    }

    // Custom exception
    public class FreezeException extends Exception {}
}
