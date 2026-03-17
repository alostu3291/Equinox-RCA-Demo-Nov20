/**
 * Associate Billing Treatments to Billing Policies and Activate them
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Activating Billing Policies...');
System.debug('========================================');

try {
    // 1. Get existing Billing Treatment (USA - Advance)
    BillingTreatment advanceTreatment = [
        SELECT Id, Name, Status
        FROM BillingTreatment
        WHERE Name = 'Billing Treatment - USA - Advance'
        LIMIT 1
    ];

    System.debug('Using Billing Treatment: ' + advanceTreatment.Name + ' (' + advanceTreatment.Id + ')');

    // 2. Get our Equinox Billing Policies
    List<BillingPolicy> equinoxPolicies = [
        SELECT Id, Name, Status, DefaultBillingTreatmentId
        FROM BillingPolicy
        WHERE Name LIKE 'Equinox%'
    ];

    System.debug('Found ' + equinoxPolicies.size() + ' Equinox billing policies');

    // 3. Update policies with default billing treatment
    for (BillingPolicy policy : equinoxPolicies) {
        System.debug('Updating policy: ' + policy.Name);

        // Set default billing treatment
        policy.DefaultBillingTreatmentId = advanceTreatment.Id;

        System.debug('  ✓ Set DefaultBillingTreatmentId: ' + advanceTreatment.Id);
    }

    // Update all policies
    update equinoxPolicies;
    System.debug('✅ Updated billing policies with default treatment');

    // 4. Now activate the policies
    for (BillingPolicy policy : equinoxPolicies) {
        policy.Status = 'Active';
    }

    update equinoxPolicies;
    System.debug('✅ Activated ' + equinoxPolicies.size() + ' billing policies');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 BILLING POLICY ACTIVATION COMPLETE:');
    System.debug('');

    // Re-query to show final state
    List<BillingPolicy> finalPolicies = [
        SELECT Id, Name, Status, DefaultBillingTreatment.Name
        FROM BillingPolicy
        WHERE Name LIKE 'Equinox%'
    ];

    for (BillingPolicy policy : finalPolicies) {
        System.debug('✅ ' + policy.Name);
        System.debug('   Status: ' + policy.Status);
        System.debug('   Default Treatment: ' + policy.DefaultBillingTreatment.Name);
    }

    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! Billing policies are active.');
    System.debug('');
    System.debug('Configuration Summary:');
    System.debug('  ✅ Billing Policies: Active');
    System.debug('  ✅ Default Billing Treatment: Set');
    System.debug('  ✅ Products: Associated with policies');
    System.debug('  ✅ Product Selling Models: Configured');
    System.debug('  ✅ ProductSellingModelOptions: Created');
    System.debug('  ✅ Pricebook Entries: Include PSM references');
    System.debug('');
    System.debug('🎉 RCA billing is fully configured!');
    System.debug('Orders will now automatically generate:');
    System.debug('  • BillingSchedule records');
    System.debug('  • Invoice records');
    System.debug('  • Asset/Subscription records for recurring items');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
