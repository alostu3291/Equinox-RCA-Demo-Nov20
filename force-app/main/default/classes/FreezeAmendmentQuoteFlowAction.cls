/**
 * Flow Action wrapper for FreezeAmendmentQuoteService
 *
 * This invocable method can be called from Flow to automatically create
 * freeze amendment Quotes when FreezeRequests are approved.
 */
public class FreezeAmendmentQuoteFlowAction {

    @InvocableMethod(
        label='Create Freeze Amendment Quote'
        description='Creates amendment Quote for approved FreezeRequest with automatic repricing'
        category='Freeze Management'
    )
    public static List<FlowResult> createFreezeAmendmentQuote(List<FlowInput> inputs) {
        List<FlowResult> results = new List<FlowResult>();

        for (FlowInput input : inputs) {
            FlowResult result = new FlowResult();

            try {
                // Get the FreezeRequest
                FreezeRequest__c freezeRequest = [
                    SELECT Id, Asset__c, Account__c, Status__c,
                           Requested_Start_Date__c, Requested_End_Date__c,
                           Reason_Category__c, Reason_Notes__c, Decision_Type__c,
                           Amendment_ID__c
                    FROM FreezeRequest__c
                    WHERE Id = :input.freezeRequestId
                    LIMIT 1
                ];

                // Check if amendment already exists
                if (freezeRequest.Amendment_ID__c != null) {
                    result.success = true;
                    result.message = 'Amendment Quote already exists';
                    result.quoteId = freezeRequest.Amendment_ID__c;
                    results.add(result);
                    continue;
                }

                // Create the freeze amendment Quote
                FreezeAmendmentQuoteService.AmendmentResult amendmentResult =
                    FreezeAmendmentQuoteService.createFreezeAmendmentQuote(freezeRequest);

                result.success = amendmentResult.success;
                result.message = amendmentResult.message;
                result.quoteId = amendmentResult.quoteId;
                result.errorMessage = amendmentResult.error;

                System.debug('Freeze amendment Quote created from Flow: ' + amendmentResult.quoteId);

            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
                result.message = 'Error creating freeze amendment: ' + e.getMessage();
                System.debug('Error in FreezeAmendmentQuoteFlowAction: ' + e.getMessage());
                System.debug('Stack trace: ' + e.getStackTraceString());
            }

            results.add(result);
        }

        return results;
    }

    // Input for Flow
    public class FlowInput {
        @InvocableVariable(label='Freeze Request ID' required=true)
        public String freezeRequestId;
    }

    // Output for Flow
    public class FlowResult {
        @InvocableVariable(label='Success')
        public Boolean success;

        @InvocableVariable(label='Quote ID')
        public String quoteId;

        @InvocableVariable(label='Message')
        public String message;

        @InvocableVariable(label='Error Message')
        public String errorMessage;
    }
}
