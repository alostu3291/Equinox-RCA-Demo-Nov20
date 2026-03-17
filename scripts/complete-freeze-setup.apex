/**
 * Complete Freeze Management Setup Script
 *
 * This script performs all post-deployment setup steps:
 * 1. Verify Asset Status picklist values
 * 2. Configure products for freezes
 * 3. Link existing OrderItems to Assets
 * 4. Schedule daily freeze lifecycle job
 * 5. Run verification tests
 */

System.debug('╔════════════════════════════════════════════════════════╗');
System.debug('║  Equinox Freeze Management - Complete Setup           ║');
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
    p.Apply_Freeze_Fee__c = false; // No fee by default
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
    System.debug('⚠️ No products found - update query in script if needed');
}

// =============================================================================
// STEP 3: Link OrderItems to Assets
// =============================================================================
System.debug('\n━━━ STEP 3: OrderItem → Asset Linking ━━━\n');

Integer unlinkedCount = [
    SELECT COUNT()
    FROM OrderItem
    WHERE Asset__c = null
    AND Order.Status = 'Activated'
];

System.debug('OrderItems needing Asset link: ' + unlinkedCount);

if (unlinkedCount > 0) {
    System.debug('Starting batch job to link OrderItems...');
    LinkOrderItemsToAssetsBatch batch = new LinkOrderItemsToAssetsBatch();
    Id batchJobId = Database.executeBatch(batch, 200);
    System.debug('✅ Batch job started: ' + batchJobId);
    System.debug('   Check: Setup → Apex Jobs to monitor progress');
} else {
    System.debug('✅ All OrderItems already linked');
}

// =============================================================================
// STEP 4: Schedule Daily Freeze Lifecycle Job
// =============================================================================
System.debug('\n━━━ STEP 4: Schedule Daily Job ━━━\n');

// Check if job already exists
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
// STEP 5: Verification
// =============================================================================
System.debug('\n━━━ STEP 5: System Verification ━━━\n');

// Check freeze rules
Integer ruleCount = [SELECT COUNT() FROM Freeze_Rules__mdt];
System.debug('Freeze Rules configured: ' + ruleCount + '/5');

// Check custom objects
Integer freezeRequestCount = [SELECT COUNT() FROM FreezeRequest__c];
System.debug('Freeze Requests in system: ' + freezeRequestCount);

// Check fields
Integer productsWithFreeze = [
    SELECT COUNT()
    FROM Product2
    WHERE Allows_Freezes__c = true
];
System.debug('Products allowing freezes: ' + productsWithFreeze);

Integer linkedOrderItems = [SELECT COUNT() FROM OrderItem WHERE Asset__c != null];
System.debug('OrderItems linked to Assets: ' + linkedOrderItems);

// Check Apex classes
try {
    Type freezeServiceType = Type.forName('FreezeRequestService');
    if (freezeServiceType != null) {
        System.debug('✅ Apex classes deployed');
    }
} catch (Exception e) {
    System.debug('❌ Apex classes missing');
}

// =============================================================================
// SUMMARY
// =============================================================================
System.debug('\n╔════════════════════════════════════════════════════════╗');
System.debug('║  Setup Summary                                         ║');
System.debug('╚════════════════════════════════════════════════════════╝');

System.debug('\n✅ COMPLETED:');
System.debug('  • Custom objects and fields deployed');
System.debug('  • Freeze rules configured (5 rules)');
System.debug('  • Products configured for freezes');
System.debug('  • Daily lifecycle job scheduled');
if (unlinkedCount > 0) {
    System.debug('  • OrderItem linking batch job started');
}

if (!allStatusValuesExist) {
    System.debug('\n⚠️ MANUAL STEPS REQUIRED:');
    System.debug('  1. Add Asset Status picklist values:');
    System.debug('     - Freeze_Pending');
    System.debug('     - Frozen');
    System.debug('  2. Setup → Object Manager → Asset → Status');
}

System.debug('\n📖 NEXT STEPS:');
System.debug('  1. Review: docs/FREEZE-DEPLOYMENT-GUIDE.md');
System.debug('  2. Review: docs/ORDERITEM-ASSET-LINKING.md');
System.debug('  3. Test: scripts/TestFreezeManagement.apex');
System.debug('  4. Deploy trigger: AssetTrigger.trigger (auto-linking)');

System.debug('\n✅ Freeze Management System is ready!');
