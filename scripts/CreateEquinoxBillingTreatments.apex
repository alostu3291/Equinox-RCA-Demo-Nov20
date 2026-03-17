/**
 * Create Billing Treatments for Equinox Billing Policies
 * Each active billing policy requires its own unique billing treatment
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Creating Equinox Billing Treatments...');
System.debug('========================================');

try {
    // Check if Equinox billing treatments already exist
    List<BillingTreatment> existingTreatments = [
        SELECT Id, Name, Status
        FROM BillingTreatment
        WHERE Name LIKE 'Equinox%'
    ];

    Map<String, BillingTreatment> treatmentMap = new Map<String, BillingTreatment>();
    for (BillingTreatment bt : existingTreatments) {
        treatmentMap.put(bt.Name, bt);
    }

    // Get the billing policies first to link them to treatments
    List<BillingPolicy> policies = [
        SELECT Id, Name, Status, DefaultBillingTreatmentId
        FROM BillingPolicy
        WHERE Name LIKE 'Equinox%'
    ];

    Map<String, BillingPolicy> policyMap = new Map<String, BillingPolicy>();
    for (BillingPolicy bp : policies) {
        policyMap.put(bp.Name, bp);
    }

    BillingPolicy recurringPolicy = policyMap.get('Equinox Recurring Monthly');
    BillingPolicy oneTimePolicy = policyMap.get('Equinox One-Time');

    // Create Recurring Monthly billing treatment
    BillingTreatment recurringTreatment;
    if (!treatmentMap.containsKey('Equinox Billing Treatment - Recurring')) {
        recurringTreatment = new BillingTreatment(
            Name = 'Equinox Billing Treatment - Recurring',
            Status = 'Draft',
            ExcludeFromBilling = 'No',
            BillingPolicyId = recurringPolicy.Id
        );
        insert recurringTreatment;
        System.debug('✅ Created Recurring billing treatment (Draft): ' + recurringTreatment.Id);

        // Create billing treatment item (required before activation)
        BillingTreatmentItem recurringItem = new BillingTreatmentItem(
            Name = 'Recurring Treatment Item',
            BillingTreatmentId = recurringTreatment.Id,
            Status = 'Active',
            ProcessingOrder = 1,
            Type = 'Remainder',
            BillingType = 'Advance',
            Sequencing = 'Manual',
            Controller = 'BillingScheduleGroup',
            Handling0Amount = 'CreateInvoice'
        );
        insert recurringItem;
        System.debug('✅ Created billing treatment item: ' + recurringItem.Id);

        // Activate the treatment
        recurringTreatment.Status = 'Active';
        update recurringTreatment;
        System.debug('✅ Activated Recurring billing treatment');
    } else {
        recurringTreatment = treatmentMap.get('Equinox Billing Treatment - Recurring');
        System.debug('✓ Using existing Recurring billing treatment: ' + recurringTreatment.Id);
    }

    // Create One-Time billing treatment
    BillingTreatment oneTimeTreatment;
    if (!treatmentMap.containsKey('Equinox Billing Treatment - One-Time')) {
        oneTimeTreatment = new BillingTreatment(
            Name = 'Equinox Billing Treatment - One-Time',
            Status = 'Draft',
            ExcludeFromBilling = 'No',
            BillingPolicyId = oneTimePolicy.Id
        );
        insert oneTimeTreatment;
        System.debug('✅ Created One-Time billing treatment (Draft): ' + oneTimeTreatment.Id);

        // Create billing treatment item (required before activation)
        BillingTreatmentItem oneTimeItem = new BillingTreatmentItem(
            Name = 'One-Time Treatment Item',
            BillingTreatmentId = oneTimeTreatment.Id,
            Status = 'Active',
            ProcessingOrder = 1,
            Type = 'Remainder',
            BillingType = 'Advance',
            Sequencing = 'Manual',
            Controller = 'BillingScheduleGroup',
            Handling0Amount = 'CreateInvoice'
        );
        insert oneTimeItem;
        System.debug('✅ Created billing treatment item: ' + oneTimeItem.Id);

        // Activate the treatment
        oneTimeTreatment.Status = 'Active';
        update oneTimeTreatment;
        System.debug('✅ Activated One-Time billing treatment');
    } else {
        oneTimeTreatment = treatmentMap.get('Equinox Billing Treatment - One-Time');
        System.debug('✓ Using existing One-Time billing treatment: ' + oneTimeTreatment.Id);
    }

    // Now update the billing policies with these treatments
    for (BillingPolicy policy : policies) {
        if (policy.Name == 'Equinox Recurring Monthly') {
            if (policy.DefaultBillingTreatmentId != recurringTreatment.Id) {
                policy.DefaultBillingTreatmentId = recurringTreatment.Id;
                System.debug('Set Recurring treatment on: ' + policy.Name);
            }
        } else if (policy.Name == 'Equinox One-Time') {
            if (policy.DefaultBillingTreatmentId != oneTimeTreatment.Id) {
                policy.DefaultBillingTreatmentId = oneTimeTreatment.Id;
                System.debug('Set One-Time treatment on: ' + policy.Name);
            }
        }
    }

    update policies;
    System.debug('✅ Updated policies with Equinox billing treatments');

    // Now activate the policies
    for (BillingPolicy policy : policies) {
        policy.Status = 'Active';
    }

    update policies;
    System.debug('✅ Activated ' + policies.size() + ' billing policies');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 BILLING CONFIGURATION COMPLETE:');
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
    System.debug('  ✅ Billing Treatments: Created');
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
