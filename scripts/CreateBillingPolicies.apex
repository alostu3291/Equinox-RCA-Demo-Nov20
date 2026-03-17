/**
 * Create Billing Policies for Equinox Products
 * Sets up appropriate billing treatments for recurring and one-time products
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Creating Billing Policies...');
System.debug('========================================');

try {
    // 1. Get or Create Billing Treatments
    BillingTreatment recurringTreatment;
    BillingTreatment oneTimeTreatment;

    // Check for existing billing treatments
    List<BillingTreatment> existingTreatments = [
        SELECT Id, Name, BillingFrequency
        FROM BillingTreatment
        WHERE Name IN ('Recurring Monthly Billing', 'One-Time Billing')
    ];

    Map<String, BillingTreatment> treatmentMap = new Map<String, BillingTreatment>();
    for (BillingTreatment bt : existingTreatments) {
        treatmentMap.put(bt.Name, bt);
    }

    // Create Recurring Monthly treatment if it doesn't exist
    if (!treatmentMap.containsKey('Recurring Monthly Billing')) {
        recurringTreatment = new BillingTreatment(
            Name = 'Recurring Monthly Billing',
            BillingFrequency = 'Monthly',
            StartDateCalculation = 'Order Activation Date',
            BillingTiming = 'Bill in Advance'
        );
        insert recurringTreatment;
        System.debug('Created Recurring Monthly Billing treatment: ' + recurringTreatment.Id);
    } else {
        recurringTreatment = treatmentMap.get('Recurring Monthly Billing');
        System.debug('Using existing Recurring Monthly Billing treatment: ' + recurringTreatment.Id);
    }

    // Create One-Time treatment if it doesn't exist
    if (!treatmentMap.containsKey('One-Time Billing')) {
        oneTimeTreatment = new BillingTreatment(
            Name = 'One-Time Billing',
            BillingFrequency = 'Invoice Plan',
            StartDateCalculation = 'Order Activation Date',
            BillingTiming = 'Bill in Advance'
        );
        insert oneTimeTreatment;
        System.debug('Created One-Time Billing treatment: ' + oneTimeTreatment.Id);
    } else {
        oneTimeTreatment = treatmentMap.get('One-Time Billing');
        System.debug('Using existing One-Time Billing treatment: ' + oneTimeTreatment.Id);
    }

    // 2. Get all Equinox products
    List<Product2> products = [
        SELECT Id, Name, ProductCode, Family
        FROM Product2
        WHERE ProductCode LIKE 'EQ_%'
        AND IsActive = true
    ];

    System.debug('Found ' + products.size() + ' Equinox products');

    // 3. Get Product Selling Models
    Map<Id, ProductSellingModel> psmMap = new Map<Id, ProductSellingModel>([
        SELECT Id, Name, SellingModelType
        FROM ProductSellingModel
        WHERE Name IN ('Evergreen Monthly', 'One-Time')
    ]);

    Id evergreenMonthlyId;
    Id oneTimeId;

    for (ProductSellingModel psm : psmMap.values()) {
        if (psm.Name == 'Evergreen Monthly') {
            evergreenMonthlyId = psm.Id;
        } else if (psm.Name == 'One-Time') {
            oneTimeId = psm.Id;
        }
    }

    System.debug('Evergreen Monthly PSM: ' + evergreenMonthlyId);
    System.debug('One-Time PSM: ' + oneTimeId);

    // 4. Delete existing billing policies for these products
    List<BillingPolicy> existingPolicies = [
        SELECT Id
        FROM BillingPolicy
        WHERE ProductId IN :products
    ];

    if (!existingPolicies.isEmpty()) {
        delete existingPolicies;
        System.debug('Deleted ' + existingPolicies.size() + ' existing billing policies');
    }

    // 5. Create Billing Policies for each product
    List<BillingPolicy> billingPolicies = new List<BillingPolicy>();

    for (Product2 product : products) {
        BillingPolicy policy = new BillingPolicy();
        policy.ProductId = product.Id;
        policy.Name = product.Name + ' Billing Policy';

        // Determine which billing treatment and PSM to use
        if (product.ProductCode == 'EQ_PT_6' || product.ProductCode == 'EQ_PT_12' || product.Family == 'Fee') {
            // One-time products
            policy.BillingTreatmentId = oneTimeTreatment.Id;
            policy.ProductSellingModelId = oneTimeId;
            System.debug('Creating One-Time billing policy for: ' + product.Name);
        } else if (product.Family == 'Membership' || product.Family == 'Add-On') {
            // Recurring products
            policy.BillingTreatmentId = recurringTreatment.Id;
            policy.ProductSellingModelId = evergreenMonthlyId;
            System.debug('Creating Recurring billing policy for: ' + product.Name);
        }

        billingPolicies.add(policy);
    }

    // Insert billing policies
    insert billingPolicies;
    System.debug('✅ Created ' + billingPolicies.size() + ' billing policies');

    System.debug('');
    System.debug('========================================');
    System.debug('📋 SUMMARY:');
    System.debug('');
    System.debug('BILLING TREATMENTS:');
    System.debug('  • Recurring Monthly Billing: ' + recurringTreatment.Id);
    System.debug('  • One-Time Billing: ' + oneTimeTreatment.Id);
    System.debug('');
    System.debug('BILLING POLICIES CREATED:');
    System.debug('  • Evergreen Monthly (6 products): Memberships, Family Add-On, Digital');
    System.debug('  • One-Time (5 products): Initiation Fees, PT Packages');
    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! Billing policies configured.');
    System.debug('Products ready for automated billing!');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
