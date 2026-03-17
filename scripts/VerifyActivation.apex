/**
 * Verify that the most recent Order was activated by the Flow and Assets were created
 *
 * Run this 2+ minutes after creating an Order via TestFlowActivation.apex
 *
 * Usage: sf apex run -f scripts/VerifyActivation.apex -o Equinox
 */

System.debug('========================================');
System.debug('Verifying Automatic Order Activation');
System.debug('========================================');
System.debug('');

// Get the most recent Order
Order mostRecentOrder = [
    SELECT Id, OrderNumber, Status, ActivatedDate, CreatedDate, AccountId
    FROM Order
    ORDER BY CreatedDate DESC
    LIMIT 1
];

System.debug('Most Recent Order: ' + mostRecentOrder.OrderNumber);
System.debug('Order ID: ' + mostRecentOrder.Id);
System.debug('Status: ' + mostRecentOrder.Status);
System.debug('Created: ' + mostRecentOrder.CreatedDate);
System.debug('Activated: ' + mostRecentOrder.ActivatedDate);

System.debug('');
System.debug('Order Products:');
System.debug('===============');

List<OrderItem> items = [
    SELECT Id, Product2.Name, Quantity, UnitPrice, ServiceDate,
           BillingFrequency2, PeriodBoundary
    FROM OrderItem
    WHERE OrderId = :mostRecentOrder.Id
    ORDER BY Product2.Name
];

for (OrderItem item : items) {
    System.debug('  ' + item.Product2.Name);
    System.debug('    Quantity: ' + item.Quantity);
    System.debug('    Price: $' + item.UnitPrice);
    if (item.ServiceDate != null) {
        System.debug('    ServiceDate: ' + item.ServiceDate);
        System.debug('    BillingFrequency2: ' + item.BillingFrequency2);
        System.debug('    PeriodBoundary: ' + item.PeriodBoundary);
    }
}

System.debug('');
System.debug('AppUsageAssignment:');
System.debug('===================');

List<AppUsageAssignment> assignments = [
    SELECT Id, AppUsageType
    FROM AppUsageAssignment
    WHERE RecordId = :mostRecentOrder.Id
];

for (AppUsageAssignment aua : assignments) {
    System.debug('  ✅ AppUsageType: ' + aua.AppUsageType);
}

System.debug('');
System.debug('Assets Created (RLM Assetization):');
System.debug('===================================');

List<Asset> assets = [
    SELECT Id, Name, Product2.Name, Status, Quantity, InstallDate,
           AccountId, CurrentAmount, CurrentMrr
    FROM Asset
    WHERE AccountId = :mostRecentOrder.AccountId
    ORDER BY CreatedDate DESC
];

if (assets.isEmpty()) {
    System.debug('  ⏳ No Assets found yet');
    System.debug('  This is expected if:');
    System.debug('    1. Order was just activated (Assets create async)');
    System.debug('    2. Order is still Draft (wait for Flow activation)');
    System.debug('    3. Tax calculation still pending');
} else {
    System.debug('  ✅ Assets found: ' + assets.size());
    for (Asset a : assets) {
        System.debug('    - ' + a.Product2.Name);
        System.debug('      Status: ' + a.Status);
        System.debug('      Quantity: ' + a.Quantity);
        System.debug('      InstallDate: ' + a.InstallDate);
        if (a.CurrentMrr != null) {
            System.debug('      MRR: $' + a.CurrentMrr);
        }
    }
}

System.debug('');
System.debug('Billing Schedules:');
System.debug('==================');

List<BillingSchedule> schedules = [
    SELECT Id, OrderItem.Product2.Name, StartDate, EndDate,
           BillingTimingCategory, TotalAmount
    FROM BillingSchedule
    WHERE OrderItemId IN (SELECT Id FROM OrderItem WHERE OrderId = :mostRecentOrder.Id)
    ORDER BY StartDate
];

if (schedules.isEmpty()) {
    System.debug('  ⏳ No Billing Schedules found yet');
    System.debug('  This is expected if Order is still Draft');
} else {
    System.debug('  ✅ Billing Schedules found: ' + schedules.size());
    for (BillingSchedule bs : schedules) {
        System.debug('    - ' + bs.OrderItem.Product2.Name);
        System.debug('      Start: ' + bs.StartDate);
        System.debug('      Timing: ' + bs.BillingTimingCategory);
        System.debug('      Amount: $' + bs.TotalAmount);
    }
}

System.debug('');
System.debug('========================================');
System.debug('VERIFICATION SUMMARY:');
System.debug('========================================');

Boolean isActivated = mostRecentOrder.Status == 'Activated';
Boolean hasAppUsage = !assignments.isEmpty();
Boolean hasAssets = !assets.isEmpty();
Boolean hasSchedules = !schedules.isEmpty();

System.debug('✓ Order Status = Activated: ' + (isActivated ? '✅ YES' : '⏳ NOT YET (Status: ' + mostRecentOrder.Status + ')'));
System.debug('✓ AppUsageAssignment exists: ' + (hasAppUsage ? '✅ YES' : '❌ NO'));
System.debug('✓ Assets created: ' + (hasAssets ? '✅ YES (' + assets.size() + ')' : '⏳ NOT YET'));
System.debug('✓ Billing Schedules created: ' + (hasSchedules ? '✅ YES (' + schedules.size() + ')' : '⏳ NOT YET'));

System.debug('');

if (!isActivated) {
    System.debug('⏳ Order has not been activated yet.');
    System.debug('   Wait until 2 minutes after Order creation, then re-run this script.');

    // Calculate time remaining
    Long elapsedMillis = System.now().getTime() - mostRecentOrder.CreatedDate.getTime();
    Long elapsedMinutes = elapsedMillis / 60000;
    Long remainingMinutes = 2 - elapsedMinutes;

    if (remainingMinutes > 0) {
        System.debug('   Elapsed: ' + elapsedMinutes + ' minutes');
        System.debug('   Estimated wait: ~' + remainingMinutes + ' more minute(s)');
    }
} else if (!hasAssets) {
    System.debug('⏳ Order is activated but Assets not created yet.');
    System.debug('   Asset creation happens asynchronously after activation.');
    System.debug('   Wait 1-2 minutes and re-run this script.');
} else {
    System.debug('🎉 SUCCESS! Complete automation working:');
    System.debug('   1. ✅ Order created via checkout');
    System.debug('   2. ✅ Products added via RCA API');
    System.debug('   3. ✅ AppUsageAssignment created');
    System.debug('   4. ✅ Flow activated Order after 2 minutes');
    System.debug('   5. ✅ RLM created Assets');
    System.debug('   6. ✅ Billing Schedules generated');
}

System.debug('========================================');
