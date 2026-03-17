/**
 * Test the getAvailableProducts method (what LWC calls)
 *
 * Usage: sf apex run -f scripts/TestProductList.apex -o Equinox
 */

System.debug('========================================');
System.debug('Testing Product List for LWC');
System.debug('========================================');

// Create test data
Account acc = new Account(Name = 'Test - ' + DateTime.now().getTime());
insert acc;

Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];
Order ord = new Order(
    AccountId = acc.Id,
    EffectiveDate = Date.today(),
    Pricebook2Id = pb.Id,
    Status = 'Draft',
    Type = 'New'
);
insert ord;

System.debug('✅ Order: ' + ord.Id);
System.debug('');

// Call the method that LWC will call
List<PlaceSalesTransactionFlowAction.ProductInfo> products =
    PlaceSalesTransactionFlowAction.getAvailableProducts(ord.Id);

System.debug('📦 Available Products: ' + products.size());
System.debug('');

for (PlaceSalesTransactionFlowAction.ProductInfo product : products) {
    System.debug('Product:');
    System.debug('  Name: ' + product.productName);
    System.debug('  Price: $' + product.unitPrice);
    System.debug('  Type: ' + product.sellingModelType);
    System.debug('  PBE ID: ' + product.id);
    System.debug('');
}

System.debug('========================================');
System.debug('✅ This is what users will see in the LWC!');
System.debug('========================================');
