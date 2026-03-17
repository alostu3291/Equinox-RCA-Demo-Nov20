// Enable freezes for the test asset's product
Asset testAsset = [SELECT Id, Product2Id FROM Asset LIMIT 1];
System.debug('Asset: ' + testAsset.Id);
System.debug('Product ID: ' + testAsset.Product2Id);

Product2 product = [SELECT Id, Name, Allows_Freezes__c FROM Product2 WHERE Id = :testAsset.Product2Id];
System.debug('Product: ' + product.Name);
System.debug('Current Allows_Freezes__c: ' + product.Allows_Freezes__c);

if (!product.Allows_Freezes__c) {
    product.Allows_Freezes__c = true;
    update product;
    System.debug('✅ Updated product to allow freezes');
} else {
    System.debug('✅ Product already allows freezes');
}
