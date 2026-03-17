/**
 * Apex class to automatically reprice Quotes using RCA PlaceSalesTransaction
 *
 * This invocable method can be called from Flow or directly from Apex
 * to reprice quotes after creation or modification.
 */
public class RepriceQuotesPST {

    /**
     * Asynchronous wrapper to call repricing from user-initiated context
     * Use this when calling from LWC or synchronous Apex triggered by user actions
     */
    @future
    public static void repriceQuotesAsync(List<String> ids) {
        repriceQuotesPST(ids);
    }

    @InvocableMethod(label='Reprice Quotes PST' category='Quote')
    public static void repriceQuotesPST(List<String> ids) {
        RevSalesTrxn.PricingPreferenceEnum pricingPreference = RevSalesTrxn.PricingPreferenceEnum.FORCE;
        RevSalesTrxn.ConfigurationExecutionEnum configEnum = RevSalesTrxn.ConfigurationExecutionEnum.SYSTEM;
        RevSalesTrxn.ConfigurationOptionsInput config = new RevSalesTrxn.ConfigurationOptionsInput();
        config.addDefaultConfiguration = true;
        config.executeConfigurationRules = true;
        config.validateAmendRenewCancel = true;
        config.validateProductCatalog = true;

        for (String id : ids) {
            RevSalesTrxn.RecordResource quoteRecord = new RevSalesTrxn.RecordResource(Quote.getSObjectType(), 'PATCH', id);
            RevSalesTrxn.RecordWithReferenceRequest quoteObject = new RevSalesTrxn.RecordWithReferenceRequest('refQuote', quoteRecord);

            List<RevSalesTrxn.RecordWithReferenceRequest> records = new List<RevSalesTrxn.RecordWithReferenceRequest>();
            records.add(quoteObject);

            RevSalesTrxn.GraphRequest graph = new RevSalesTrxn.GraphRequest('myGraphId', records);
            RevSalesTrxn.PlaceSalesTransactionExecutor.execute(graph, pricingPreference, configEnum, config, null);
        }
    }
}
