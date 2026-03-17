/**
 * Step 1: Create Order via DML
 * Run this first, then copy the Order ID for Step 2
 *
 * Usage: sf apex run -f scripts/TestPlaceTransactionAPI_Step1.apex -o Equinox
 */

// Get test data
Account testAccount = [SELECT Id FROM Account LIMIT 1];
Pricebook2 standardPB = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];

// Create Order via DML
Order newOrder = new Order(
    AccountId = testAccount.Id,
    EffectiveDate = Date.today(),
    Pricebook2Id = standardPB.Id,
    Status = 'Draft',
    Type = 'New'
);
insert newOrder;

System.debug('✅ Created Order via DML');
System.debug('📋 Order ID: ' + newOrder.Id);
System.debug('');
System.debug('Next step: Copy this Order ID and use it in TestPlaceTransactionAPI_Step2.apex');
