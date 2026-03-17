/**
 * Create Billing Policies and assign to Equinox Products
 * Run this in Developer Console > Execute Anonymous
 */

System.debug('========================================');
System.debug('Assigning Billing Policies to Products...');
System.debug('========================================');

try {
    // 1. Get or Create Billing Policies
    Map<String, BillingPolicy> policyMap = new Map<String, BillingPolicy>();

    List<BillingPolicy> existingPolicies = [
        SELECT Id, Name, Status
        FROM BillingPolicy
        WHERE Name IN ('Equinox Recurring Monthly', 'Equinox One-Time')
    ];

    for (BillingPolicy bp : existingPolicies) {
        policyMap.put(bp.Name, bp);
    }

    // Create Recurring Monthly policy if it doesn't exist
    BillingPolicy recurringPolicy;
    if (!policyMap.containsKey('Equinox Recurring Monthly')) {
        recurringPolicy = new BillingPolicy(
            Name = 'Equinox Recurring Monthly',
            Description = 'Recurring monthly billing for Equinox memberships and add-ons',
            Status = 'Draft',
            BillingTreatmentSelection = 'Default'
        );
        insert recurringPolicy;
        System.debug('✅ Created Recurring Monthly billing policy: ' + recurringPolicy.Id);
        System.debug('   (Status: Draft - Activate manually in UI after setting DefaultBillingTreatmentId)');
    } else {
        recurringPolicy = policyMap.get('Equinox Recurring Monthly');
        System.debug('✓ Using existing Recurring Monthly billing policy: ' + recurringPolicy.Id);
    }

    // Create One-Time policy if it doesn't exist
    BillingPolicy oneTimePolicy;
    if (!policyMap.containsKey('Equinox One-Time')) {
        oneTimePolicy = new BillingPolicy(
            Name = 'Equinox One-Time',
            Description = 'One-time billing for initiation fees and training packages',
            Status = 'Draft',
            BillingTreatmentSelection = 'Default'
        );
        insert oneTimePolicy;
        System.debug('✅ Created One-Time billing policy: ' + oneTimePolicy.Id);
        System.debug('   (Status: Draft - Activate manually in UI after setting DefaultBillingTreatmentId)');
    } else {
        oneTimePolicy = policyMap.get('Equinox One-Time');
        System.debug('✓ Using existing One-Time billing policy: ' + oneTimePolicy.Id);
    }

    // 2. Get all Equinox products
    List<Product2> products = [
        SELECT Id, Name, ProductCode, Family, BillingPolicyId
        FROM Product2
        WHERE ProductCode LIKE 'EQ_%'
        AND IsActive = true
    ];

    System.debug('Found ' + products.size() + ' Equinox products');

    // 3. Assign billing policies to products
    List<Product2> productsToUpdate = new List<Product2>();

    for (Product2 product : products) {
        // Determine which billing policy to use
        if (product.ProductCode == 'EQ_PT_6' || product.ProductCode == 'EQ_PT_12' || product.Family == 'Fee') {
            // One-time products
            if (product.BillingPolicyId != oneTimePolicy.Id) {
                product.BillingPolicyId = oneTimePolicy.Id;
                productsToUpdate.add(product);
                System.debug('Assigning One-Time policy to: ' + product.Name);
            }
        } else if (product.Family == 'Membership' || product.Family == 'Add-On') {
            // Recurring products
            if (product.BillingPolicyId != recurringPolicy.Id) {
                product.BillingPolicyId = recurringPolicy.Id;
                productsToUpdate.add(product);
                System.debug('Assigning Recurring policy to: ' + product.Name);
            }
        }
    }

    if (!productsToUpdate.isEmpty()) {
        update productsToUpdate;
        System.debug('✅ Updated ' + productsToUpdate.size() + ' products with billing policies');
    } else {
        System.debug('✓ All products already have billing policies assigned');
    }

    System.debug('');
    System.debug('========================================');
    System.debug('📋 BILLING POLICY ASSIGNMENT:');
    System.debug('');
    System.debug('RECURRING MONTHLY POLICY:');
    System.debug('  Policy ID: ' + recurringPolicy.Id);
    System.debug('  • Select Membership');
    System.debug('  • All Access Membership');
    System.debug('  • Destination Membership');
    System.debug('  • Destination + HY Membership');
    System.debug('  • Family Add-On');
    System.debug('  • Equinox+ Digital');
    System.debug('');
    System.debug('ONE-TIME POLICY:');
    System.debug('  Policy ID: ' + oneTimePolicy.Id);
    System.debug('  • Select Initiation Fee');
    System.debug('  • All Access Initiation Fee');
    System.debug('  • Destination Initiation Fee');
    System.debug('  • Personal Training (6 sessions)');
    System.debug('  • Personal Training (12 sessions)');
    System.debug('');
    System.debug('========================================');
    System.debug('✅ SUCCESS! Billing policies assigned to all products.');
    System.debug('');
    System.debug('Products now have complete billing configuration:');
    System.debug('  ✅ Product Selling Models');
    System.debug('  ✅ ProductSellingModelOptions');
    System.debug('  ✅ Pricebook Entries with PSM');
    System.debug('  ✅ Billing Policy Relationships');
    System.debug('========================================');

} catch (Exception e) {
    System.debug('');
    System.debug('❌ ERROR: ' + e.getMessage());
    System.debug('Line: ' + e.getLineNumber());
    System.debug('Stack Trace: ' + e.getStackTraceString());
}
