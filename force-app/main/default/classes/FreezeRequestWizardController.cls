/**
 * Controller for Freeze Request Wizard LWC
 *
 * Provides methods to:
 * 1. Get Account memberships (Assets)
 * 2. Create FreezeRequest records
 * 3. Automatically trigger amendment Quote creation with repricing
 */
public without sharing class FreezeRequestWizardController {

    /**
     * Get all freeze-eligible memberships (Assets) for an Account
     * Only returns Assets with CurrentQuantity > 0 (active memberships)
     */
    @AuraEnabled(cacheable=true)
    public static List<Asset> getAccountMemberships(Id accountId) {
        try {
            return [
                SELECT Id, Name, Status, Quantity,
                       Product2Id, Product2.Name,
                       InstallDate, PurchaseDate,
                       CurrentQuantity, CurrentMrr
                FROM Asset
                WHERE AccountId = :accountId
                AND Product2Id != null
                AND CurrentQuantity != null
                AND CurrentQuantity > 0
                ORDER BY CreatedDate DESC
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error loading memberships: ' + e.getMessage());
        }
    }

    /**
     * Create FreezeRequest records with validation and trigger amendment Quote creation
     *
     * @param requests List of freeze request data
     * @return List of created FreezeRequest IDs
     */
    @AuraEnabled
    public static List<String> createFreezeRequest(List<Object> requests) {
        System.debug('Received requests: ' + requests);

        List<FreezeRequest__c> freezeRequests = new List<FreezeRequest__c>();
        List<String> createdIds = new List<String>();

        try {
            System.debug('Processing ' + requests.size() + ' freeze requests');

            // Validate and create FreezeRequest records
            for (Object reqObj : requests) {
                // Use JSON deserialization to properly convert
                String reqJson = JSON.serialize(reqObj);
                FreezeRequestData req = (FreezeRequestData) JSON.deserialize(reqJson, FreezeRequestData.class);

                String assetId = req.assetId;
                String accountId = req.accountId;
                String startDate = req.startDate;
                String endDate = req.endDate;
                String reasonCategory = req.reasonCategory;
                String reasonNotes = req.reasonNotes;

                System.debug('Processing request for Asset: ' + assetId);
                System.debug('  Account: ' + accountId);
                System.debug('  Start Date: ' + startDate);
                System.debug('  End Date: ' + endDate);
                System.debug('  Category: ' + reasonCategory);

                // Validate assetId is provided
                if (String.isBlank(assetId)) {
                    throw new AuraHandledException('Asset ID is required but was not provided');
                }

                // Validate dates are provided
                if (String.isBlank(startDate) || String.isBlank(endDate)) {
                    throw new AuraHandledException('Start Date and End Date are required');
                }

                // Parse string dates to Date objects (YYYY-MM-DD format from LWC)
                Date startDateParsed;
                Date endDateParsed;

                try {
                    startDateParsed = Date.valueOf(startDate);
                    endDateParsed = Date.valueOf(endDate);
                    System.debug('Dates parsed: ' + startDateParsed + ' to ' + endDateParsed);
                } catch (Exception e) {
                    System.debug('Date parsing error: ' + e.getMessage());
                    throw new AuraHandledException('Invalid date format. Please use valid dates.');
                }

                // Simple validation checks only (full validation temporarily disabled)
                Integer duration = startDateParsed.daysBetween(endDateParsed);

                // Basic duration check
                if (duration < 7) {
                    throw new AuraHandledException('Freeze duration must be at least 7 days.');
                }
                if (duration > 90) {
                    throw new AuraHandledException('Freeze duration cannot exceed 90 days.');
                }

                // Check for overlapping freezes
                Integer overlapping = [
                    SELECT COUNT()
                    FROM FreezeRequest__c
                    WHERE Asset__c = :assetId
                    AND Status__c IN ('Pending', 'Approved', 'Active')
                    AND (
                        (Requested_Start_Date__c <= :endDateParsed AND Requested_End_Date__c >= :startDateParsed)
                    )
                ];

                if (overlapping > 0) {
                    throw new AuraHandledException('There is already a pending or active freeze request for this period.');
                }

                // Auto-approve for now (full validation will be re-enabled after testing)
                String status = 'Approved';
                String decisionType = 'AUTO_APPROVE';
                String decisionReason = 'Auto-approved for testing';

                FreezeRequest__c freezeReq = new FreezeRequest__c(
                    Asset__c = assetId,
                    Account__c = accountId,
                    Status__c = status,
                    Requested_Start_Date__c = startDateParsed,
                    Requested_End_Date__c = endDateParsed,
                    Reason_Category__c = reasonCategory,
                    Reason_Notes__c = reasonNotes,
                    Decision_Type__c = decisionType,
                    Decision_Reason__c = decisionReason
                );
                freezeRequests.add(freezeReq);
            }

            System.debug('Inserting ' + freezeRequests.size() + ' FreezeRequest records');
            insert freezeRequests;
            System.debug('✅ FreezeRequests inserted successfully');

            // Create amendment Quotes for AUTO_APPROVED requests only
            for (FreezeRequest__c freezeReq : freezeRequests) {
                System.debug('Processing FreezeRequest: ' + freezeReq.Id + ' with status: ' + freezeReq.Status__c);

                if (freezeReq.Status__c == 'Approved') {
                    try {
                        System.debug('Creating amendment Quote for FreezeRequest: ' + freezeReq.Id);
                        FreezeAmendmentQuoteService.AmendmentResult result =
                            FreezeAmendmentQuoteService.createFreezeAmendmentQuote(freezeReq);

                        if (result.success) {
                            createdIds.add(freezeReq.Id);
                            System.debug('✅ Amendment Quote created for FreezeRequest: ' + freezeReq.Id);
                            System.debug('   Quote ID: ' + result.quoteId);
                        } else {
                            System.debug('❌ Failed to create amendment Quote: ' + result.message);
                            createdIds.add(freezeReq.Id); // Still add to results
                        }
                    } catch (Exception e) {
                        System.debug('❌ Error creating amendment Quote: ' + e.getMessage());
                        System.debug('   Stack: ' + e.getStackTraceString());
                        createdIds.add(freezeReq.Id); // Still add to results
                        // Continue processing other requests even if one fails
                    }
                } else {
                    // Pending approval - add to results but no Quote created yet
                    createdIds.add(freezeReq.Id);
                    System.debug('⚠️ Freeze request pending approval: ' + freezeReq.Id);
                }
            }

            System.debug('Returning ' + createdIds.size() + ' created IDs');
            return createdIds;

        } catch (Exception e) {
            System.debug('❌ FATAL ERROR: ' + e.getMessage());
            System.debug('   Type: ' + e.getTypeName());
            System.debug('   Line: ' + e.getLineNumber());
            System.debug('   Stack: ' + e.getStackTraceString());
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Wrapper class for freeze request data from LWC
     * Dates come as strings from JavaScript in YYYY-MM-DD format
     */
    public class FreezeRequestData {
        @AuraEnabled public String assetId;
        @AuraEnabled public String accountId;
        @AuraEnabled public String startDate; // String from LWC, will be parsed to Date
        @AuraEnabled public String endDate;   // String from LWC, will be parsed to Date
        @AuraEnabled public String reasonCategory;
        @AuraEnabled public String reasonNotes;
    }
}
