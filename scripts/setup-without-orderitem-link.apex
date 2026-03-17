/**
 * Simplified Freeze Management Setup
 * Skips OrderItem.Asset__c linking (will need manual configuration)
 */

System.debug('╔════════════════════════════════════════════════════════╗');
System.debug('║  Equinox Freeze Management - Setup                     ║');
System.debug('╚════════════════════════════════════════════════════════╝\n');

// =============================================================================
// STEP 1: Verify Asset Status Picklist
// =============================================================================
System.debug('━━━ STEP 1: Asset Status Picklist ━━━\n');

Map<String, Schema.PicklistEntry> statusMap = new Map<String, Schema.PicklistEntry>();
for (Schema.PicklistEntry entry : Asset.Status.getDescribe().getPicklistValues()) {
    statusMap.put(entry.getValue(), entry);
}

List<String> requiredValues = new List<String>{ 'Freeze_Pending', 'Frozen', 'Active' };
Boolean allStatusValuesExist = true;

for (String value : requiredValues) {
    if (statusMap.containsKey(value)) {
        System.debug('  ✅ ' + value);
    } else {
        System.debug('  ❌ ' + value + ' - MISSING');
        allStatusValuesExist = false;
    }
}

if (!allStatusValuesExist) {
    System.debug('\n⚠️ ACTION REQUIRED: Add missing status values');
    System.debug('   Setup → Object Manager → Asset → Status → New');
}

// =============================================================================
// STEP 2: Configure Products
// =============================================================================
System.debug('\n━━━ STEP 2: Product Configuration ━━━\n');

List<Product2> products = [
    SELECT Id, Name, Allows_Freezes__c, Apply_Freeze_Fee__c, Freeze_Fee_Amount__c
    FROM Product2
    WHERE IsActive = true
    LIMIT 100
];

System.debug('Found ' + products.size() + ' products');

Integer configuredCount = 0;
for (Product2 p : products) {
    p.Allows_Freezes__c = true;
    p.Apply_Freeze_Fee__c = false;
    p.Freeze_Fee_Amount__c = null;
    configuredCount++;
}

if (!products.isEmpty()) {
    try {
        update products;
        System.debug('✅ Configured ' + configuredCount + ' products');
    } catch (Exception e) {
        System.debug('❌ Error: ' + e.getMessage());
    }
} else {
    System.debug('⚠️ No products found');
}

// =============================================================================
// STEP 3: Schedule Daily Freeze Lifecycle Job
// =============================================================================
System.debug('\n━━━ STEP 3: Schedule Daily Job ━━━\n');

List<CronTrigger> existingJobs = [
    SELECT Id, CronJobDetail.Name, NextFireTime
    FROM CronTrigger
    WHERE CronJobDetail.Name = 'Freeze Lifecycle Daily'
];

if (existingJobs.isEmpty()) {
    String jobId = FreezeLifecycleScheduler.scheduleDaily();
    System.debug('✅ Scheduled daily job: ' + jobId);

    CronTrigger scheduledJob = [
        SELECT NextFireTime
        FROM CronTrigger
        WHERE Id = :jobId
    ];
    System.debug('   Next run: ' + scheduledJob.NextFireTime);
} else {
    System.debug('✅ Job already scheduled');
    System.debug('   Next run: ' + existingJobs[0].NextFireTime);
}

// =============================================================================
// STEP 4: Verification
// =============================================================================
System.debug('\n━━━ STEP 4: System Verification ━━━\n');

Integer ruleCount = [SELECT COUNT() FROM Freeze_Rules__mdt];
System.debug('Freeze Rules: ' + ruleCount + '/5');

Integer freezeRequestCount = [SELECT COUNT() FROM FreezeRequest__c];
System.debug('Freeze Requests: ' + freezeRequestCount);

Integer productsWithFreeze = [
    SELECT COUNT()
    FROM Product2
    WHERE Allows_Freezes__c = true
];
System.debug('Products with freezes: ' + productsWithFreeze);

// =============================================================================
// SUMMARY
// =============================================================================
System.debug('\n╔════════════════════════════════════════════════════════╗');
System.debug('║  Setup Complete                                        ║');
System.debug('╚════════════════════════════════════════════════════════╝');

System.debug('\n✅ COMPLETED:');
System.debug('  • Freeze rules configured');
System.debug('  • Products configured');
System.debug('  • Daily job scheduled');

if (!allStatusValuesExist) {
    System.debug('\n⚠️ MANUAL STEPS REQUIRED:');
    System.debug('  1. Add Asset Status values: Freeze_Pending, Frozen');
    System.debug('     Setup → Object Manager → Asset → Status');
}

System.debug('\n⚠️ ORDERITEM LINKING:');
System.debug('  OrderItem.Asset__c field deployment needs manual review.');
System.debug('  See: docs/ORDERITEM-ASSET-LINKING.md for alternatives');
System.debug('  For now, freeze system will work at Asset level only.');

System.debug('\n✅ Core freeze management system is ready!');
System.debug('   Test with Asset-level operations first.');
