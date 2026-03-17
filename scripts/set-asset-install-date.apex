// Set InstallDate for the test asset
Asset testAsset = [SELECT Id, Name, InstallDate, PurchaseDate FROM Asset LIMIT 1];
System.debug('Asset: ' + testAsset.Name);
System.debug('Current InstallDate: ' + testAsset.InstallDate);
System.debug('Current PurchaseDate: ' + testAsset.PurchaseDate);

// Set InstallDate to 45 days ago (meets 30-day minimum)
testAsset.InstallDate = Date.today().addDays(-45);
update testAsset;

System.debug('✅ Updated InstallDate to: ' + testAsset.InstallDate);
System.debug('   Membership age: 45 days (meets 30-day minimum)');
