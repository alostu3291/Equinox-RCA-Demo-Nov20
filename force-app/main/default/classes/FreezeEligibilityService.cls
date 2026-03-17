/**
 * Service to evaluate freeze request eligibility against standard gym industry rules
 *
 * Standard Rules:
 * - Minimum membership age: 30 days
 * - Max freezes per 12 months: 2
 * - Min freeze duration: 7 days
 * - Max freeze duration: 90 days
 * - No overlapping freezes
 * - Asset must be Active
 * - Account in good standing
 */
public with sharing class FreezeEligibilityService {

    // Decision types
    public enum DecisionType {
        AUTO_APPROVE,
        REQUIRES_APPROVAL,
        AUTO_DENY
    }

    // Result wrapper
    public class EligibilityResult {
        public Boolean isEligible;
        public DecisionType decision;
        public String reason;
        public List<String> warnings;

        public EligibilityResult() {
            this.warnings = new List<String>();
        }
    }

    /**
     * Main eligibility evaluation method
     */
    public static EligibilityResult evaluateFreeze(Id assetId, Date startDate, Date endDate) {
        EligibilityResult result = new EligibilityResult();
        result.isEligible = true; // Start as eligible, checks will set to false if failing

        // Query asset with related data
        Asset asset = queryAsset(assetId);
        if (asset == null) {
            result.isEligible = false;
            result.decision = DecisionType.AUTO_DENY;
            result.reason = 'Asset not found';
            return result;
        }

        // Run all eligibility checks
        checkMembershipAge(asset, result);
        checkFreezeHistory(asset, startDate, endDate, result);
        checkFreezeDuration(startDate, endDate, result);
        checkAssetStatus(asset, result);
        checkAccountStanding(asset.AccountId, result);
        checkProductAllowsFreezes(asset.Product2Id, result);
        checkNoOverlappingFreezes(assetId, startDate, endDate, result);

        // If any hard fail, auto-deny
        if (!result.isEligible) {
            result.decision = DecisionType.AUTO_DENY;
            return result;
        }

        // Determine if requires approval based on warnings/thresholds
        result.decision = determineApprovalRequirement(asset, startDate, endDate, result);

        return result;
    }

    /**
     * Query asset with all needed relationships
     */
    private static Asset queryAsset(Id assetId) {
        try {
            List<Asset> assets = [
                SELECT Id, Name, Status, AccountId, Product2Id,
                       InstallDate, PurchaseDate,
                       Product2.Allows_Freezes__c,
                       Account.Past_Due_Balance__c
                FROM Asset
                WHERE Id = :assetId
                LIMIT 1
            ];
            return assets.isEmpty() ? null : assets[0];
        } catch (Exception e) {
            System.debug('Error querying asset: ' + e.getMessage());
            return null;
        }
    }

    /**
     * Check: Member must be active for minimum days (default 30)
     */
    private static void checkMembershipAge(Asset asset, EligibilityResult result) {
        Integer minDays = getFreezeRule('Minimum_Membership_Age_Days', 30);
        Date memberSince = asset.InstallDate != null ? asset.InstallDate : asset.PurchaseDate;

        if (memberSince == null) {
            result.isEligible = false;
            result.reason = 'Cannot determine membership start date';
            return;
        }

        Integer daysActive = memberSince.daysBetween(Date.today());
        if (daysActive < minDays) {
            result.isEligible = false;
            result.reason = 'Membership must be active for at least ' + minDays + ' days. Current: ' + daysActive + ' days.';
        }
    }

    /**
     * Check: Max freezes per rolling 12 months (default 2)
     */
    private static void checkFreezeHistory(Asset asset, Date startDate, Date endDate, EligibilityResult result) {
        Integer maxFreezesPerYear = getFreezeRule('Max_Freezes_Per_Year', 2);
        Date oneYearAgo = Date.today().addMonths(-12);

        // Query completed freezes in last 12 months
        Integer freezeCount = [
            SELECT COUNT()
            FROM FreezeRequest__c
            WHERE Asset__c = :asset.Id
            AND Status__c IN ('Completed', 'Active', 'Approved')
            AND Actual_Start_Date__c >= :oneYearAgo
        ];

        if (freezeCount >= maxFreezesPerYear) {
            result.isEligible = false;
            result.reason = 'Maximum ' + maxFreezesPerYear + ' freezes per year already used.';
        } else if (freezeCount == maxFreezesPerYear - 1) {
            result.warnings.add('This is your last available freeze for the year.');
        }
    }

    /**
     * Check: Freeze duration within min/max bounds
     */
    private static void checkFreezeDuration(Date startDate, Date endDate, EligibilityResult result) {
        Integer minDays = getFreezeRule('Min_Freeze_Duration_Days', 7);
        Integer maxDays = getFreezeRule('Max_Freeze_Duration_Days', 90);

        Integer duration = startDate.daysBetween(endDate);

        if (duration < minDays) {
            result.isEligible = false;
            result.reason = 'Freeze duration must be at least ' + minDays + ' days.';
        } else if (duration > maxDays) {
            result.isEligible = false;
            result.reason = 'Freeze duration cannot exceed ' + maxDays + ' days.';
        }
    }

    /**
     * Check: Asset must not have an active freeze
     * Checks for existing active FreezeRequest records instead of field
     */
    private static void checkAssetStatus(Asset asset, EligibilityResult result) {
        // Check for active freeze requests
        Integer activeFreezes = [
            SELECT COUNT()
            FROM FreezeRequest__c
            WHERE Asset__c = :asset.Id
            AND Status__c IN ('Active', 'Approved')
            AND Actual_End_Date__c >= :Date.today()
        ];

        if (activeFreezes > 0) {
            result.isEligible = false;
            result.reason = 'Asset already has an active freeze.';
        }
    }

    /**
     * Check: Account must be in good standing (no past due balance)
     */
    private static void checkAccountStanding(Id accountId, EligibilityResult result) {
        Account acc = [
            SELECT Id, Past_Due_Balance__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        if (acc.Past_Due_Balance__c != null && acc.Past_Due_Balance__c > 0) {
            result.isEligible = false;
            result.reason = 'Account has past due balance. Please resolve outstanding payments before requesting a freeze.';
        }
    }

    /**
     * Check: Product must allow freezes
     */
    private static void checkProductAllowsFreezes(Id productId, EligibilityResult result) {
        Product2 product = [
            SELECT Id, Allows_Freezes__c
            FROM Product2
            WHERE Id = :productId
            LIMIT 1
        ];

        if (product.Allows_Freezes__c == false) {
            result.isEligible = false;
            result.reason = 'This membership type does not allow freezes.';
        }
    }

    /**
     * Check: No overlapping freeze requests
     */
    private static void checkNoOverlappingFreezes(Id assetId, Date startDate, Date endDate, EligibilityResult result) {
        Integer overlappingCount = [
            SELECT COUNT()
            FROM FreezeRequest__c
            WHERE Asset__c = :assetId
            AND Status__c IN ('Pending', 'Approved', 'Active')
            AND (
                (Requested_Start_Date__c <= :endDate AND Requested_End_Date__c >= :startDate)
            )
        ];

        if (overlappingCount > 0) {
            result.isEligible = false;
            result.reason = 'There is already a pending or active freeze request for this period.';
        }
    }

    /**
     * Determine if approval is required based on thresholds
     * Requires approval if:
     * - Duration > 60 days
     * - This is 2nd freeze in 12 months
     */
    private static DecisionType determineApprovalRequirement(Asset asset, Date startDate, Date endDate, EligibilityResult result) {
        Integer approvalThresholdDays = getFreezeRule('Approval_Threshold_Days', 60);
        Integer duration = startDate.daysBetween(endDate);

        // Check duration threshold
        if (duration > approvalThresholdDays) {
            result.warnings.add('Duration exceeds ' + approvalThresholdDays + ' days - requires manager approval.');
            return DecisionType.REQUIRES_APPROVAL;
        }

        // Check if this is 2nd freeze
        Date oneYearAgo = Date.today().addMonths(-12);
        Integer freezeCount = [
            SELECT COUNT()
            FROM FreezeRequest__c
            WHERE Asset__c = :asset.Id
            AND Status__c IN ('Completed', 'Active', 'Approved')
            AND Actual_Start_Date__c >= :oneYearAgo
        ];

        Integer maxFreezesPerYear = getFreezeRule('Max_Freezes_Per_Year', 2);
        if (freezeCount >= maxFreezesPerYear - 1) {
            result.warnings.add('Final freeze request for the year - requires manager approval.');
            return DecisionType.REQUIRES_APPROVAL;
        }

        // All good - auto approve
        return DecisionType.AUTO_APPROVE;
    }

    /**
     * Get freeze rule from custom metadata (with default fallback)
     */
    private static Integer getFreezeRule(String ruleName, Integer defaultValue) {
        try {
            Freeze_Rules__mdt rule = [
                SELECT Rule_Value__c
                FROM Freeze_Rules__mdt
                WHERE Rule_Name__c = :ruleName
                LIMIT 1
            ];
            return Integer.valueOf(rule.Rule_Value__c);
        } catch (Exception e) {
            return defaultValue;
        }
    }
}
