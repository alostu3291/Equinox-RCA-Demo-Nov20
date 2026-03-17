/**
 * Setup test Asset for freeze amendment testing
 * Creates Account → Order → OrderItem → Activate → Asset
 */

System.debug('═══════════════════════════════════════');
System.debug('SETUP: Creating Asset for Freeze Testing');
System.debug('═══════════════════════════════════════\n');

// Step 1: Get or create Account
System.debug('Step 1: Creating Account...');
Account testAccount = new Account(
    Name = 'Freeze Test Member - ' + Datetime.now().format('yyyy-MM-dd HH:mm')
);
insert testAccount;
System.debug('✅ Account created: ' + testAccount.Name + ' (' + testAccount.Id + ')');

// Step 2: Get standard pricebook and a product
System.debug('');
System.debug('Step 2: Getting Pricebook and Product...');
Id stdPricebookId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;

List<PricebookEntry> pbes = [
    SELECT Id, Product2Id, Product2.Name, UnitPrice
    FROM PricebookEntry
    WHERE Pricebook2Id = :stdPricebookId
    AND IsActive = true
    AND ProductSellingModelId != null
    LIMIT 1
];

if (pbes.isEmpty()) {
    System.debug('❌ No active products with ProductSellingModel found.');
    System.debug('Please ensure you have products with ProductSellingModels configured.');
    return;
}

PricebookEntry pbe = pbes[0];
System.debug('✅ Product: ' + pbe.Product2.Name);
System.debug('  Price: $' + pbe.UnitPrice);

// Step 3: Create Order
System.debug('');
System.debug('Step 3: Creating Order...');
Order testOrder = new Order(
    AccountId = testAccount.Id,
    EffectiveDate = Date.today(),
    Status = 'Draft',
    Pricebook2Id = stdPricebookId
);
insert testOrder;
System.debug('✅ Order created: ' + testOrder.Id);

// Step 4: Create OrderItem
System.debug('');
System.debug('Step 4: Creating OrderItem...');
OrderItem testOrderItem = new OrderItem(
    OrderId = testOrder.Id,
    Product2Id = pbe.Product2Id,
    PricebookEntryId = pbe.Id,
    Quantity = 1,
    UnitPrice = pbe.UnitPrice,
    ServiceDate = Date.today()
);
insert testOrderItem;
System.debug('✅ OrderItem created: ' + testOrderItem.Id);

// Step 5: Activate Order to create Asset
System.debug('');
System.debug('Step 5: Activating Order to create Asset...');
testOrder.Status = 'Activated';
update testOrder;
System.debug('✅ Order activated');

// Step 6: Query the created Asset
System.debug('');
System.debug('Step 6: Querying created Asset...');
List<Asset> createdAssets = [
    SELECT Id, Name, AccountId, Product2Id, Quantity, Status,
           Product2.Name, Account.Name
    FROM Asset
    WHERE AccountId = :testAccount.Id
    ORDER BY CreatedDate DESC
    LIMIT 1
];

if (createdAssets.isEmpty()) {
    System.debug('⚠️  No Asset created yet. This may take a moment...');
    System.debug('   Try querying again: SELECT Id, Name FROM Asset WHERE AccountId = \'' + testAccount.Id + '\'');
} else {
    Asset newAsset = createdAssets[0];
    System.debug('✅ Asset created successfully!');
    System.debug('  Asset ID: ' + newAsset.Id);
    System.debug('  Asset Name: ' + newAsset.Name);
    System.debug('  Product: ' + newAsset.Product2.Name);
    System.debug('  Status: ' + newAsset.Status);
    System.debug('  Quantity: ' + newAsset.Quantity);
}

System.debug('');
System.debug('═══════════════════════════════════════');
System.debug('SETUP COMPLETE ✅');
System.debug('═══════════════════════════════════════');
System.debug('');
System.debug('You can now run the freeze amendment test:');
System.debug('  sf apex run --file scripts/test-freeze-amendment-with-reprice.apex');
