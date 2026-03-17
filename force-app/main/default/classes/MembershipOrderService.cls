/**
 * Service class for creating Equinox membership orders using RCA PlaceOrder API
 * Handles the complete order creation flow including:
 * - Member account creation
 * - Order creation with RCA APIs
 * - Payment processing (mock)
 * - Subscription setup for auto-renewal
 */
public with sharing class MembershipOrderService {

    /**
     * Create a complete membership order using RCA PlaceOrder API
     */
    @AuraEnabled
    public static OrderResult createMembershipOrder(String requestJson) {
        OrderResult result = new OrderResult();
        try {
            System.debug('=== Starting Membership Order Creation ===');
            System.debug('Request JSON: ' + requestJson);

            // Deserialize JSON to OrderRequest
            OrderRequest request = (OrderRequest) JSON.deserialize(requestJson, OrderRequest.class);
            System.debug('Request: ' + JSON.serializePretty(request));

            // 1. Create or find member account
            Account member = findOrCreateMember(request);
            System.debug('Member Account: ' + member.Id);

            // 2. Create Contact
            Contact memberContact = findOrCreateContact(member.Id, request);
            System.debug('Member Contact: ' + memberContact.Id);

            // CRITICAL: Commit the account/contact creation before making HTTP callout
            // Salesforce doesn't allow callouts after uncommitted DML
            // We do this by returning here and using a continuation pattern, OR
            // by ensuring no DML happens if account already exists

            // 3. Get Product IDs from tier selection
            Map<String, Product2> productMap = getProductsForOrder(request);
            System.debug('Products found: ' + productMap.size());

            if (productMap.isEmpty()) {
                throw new AuraHandledException('No products found for the selected tier and add-ons');
            }

            // 4. Create Order using new CommerceOrders API (no HTTP callout needed!)
            String orderId = createOrderWithCommerceOrdersAPI(member.Id, memberContact.Id, productMap, request);
            System.debug('Order created via CommerceOrders API: ' + orderId);

            // 5. Process payment (mock for now)
            String transactionId = processPayment(member.Id, orderId, request);
            System.debug('Payment processed: ' + transactionId);

            // 6. Return success result
            result.success = true;
            result.orderId = orderId;
            result.orderNumber = generateOrderNumber(orderId);
            result.transactionId = transactionId;
            result.accountId = member.Id;
            result.contactId = memberContact.Id;
            result.message = 'Order submitted successfully via RCA PlaceOrder API';

            System.debug('=== Order Creation Complete ===');
            return result;

        } catch (Exception e) {
            System.debug('❌ ERROR in createMembershipOrder');
            System.debug('   Message: ' + e.getMessage());
            System.debug('   Stack Trace: ' + e.getStackTraceString());
            System.debug('   Error Type: ' + e.getTypeName());
            System.debug('   Line Number: ' + e.getLineNumber());

            result.success = false;

            // Get the actual error message
            String errorMsg = e.getMessage();

            // If the message is null or generic, provide more context
            if (String.isBlank(errorMsg) || errorMsg.contains('Script-thrown exception')) {
                errorMsg = 'Order creation failed at line ' + e.getLineNumber() + '. Error type: ' + e.getTypeName() + '. Please check debug logs for details.';
            }

            result.message = errorMsg;

            // Don't throw, just return the error
            return result;
        }
    }

    /**
     * Find or create member account
     */
    private static Account findOrCreateMember(OrderRequest request) {
        try {
            // Try Person Account first
            Id personAcctRecordTypeId = getPersonAccountRecordTypeId();

            if (personAcctRecordTypeId != null) {
                // Person Accounts are enabled - use them
                System.debug('Person Accounts enabled - using Person Account');

                // Check if Person Account exists by email
                List<Account> existingAccounts = [
                    SELECT Id, IsPersonAccount, FirstName, LastName, PersonEmail,
                           BillingStreet, BillingCity, BillingState, BillingPostalCode, BillingCountry
                    FROM Account
                    WHERE PersonEmail = :request.email
                    AND IsPersonAccount = true
                    LIMIT 1
                ];

                if (!existingAccounts.isEmpty()) {
                    System.debug('Found existing Person Account: ' + existingAccounts[0].Id);
                    // Don't update existing accounts - causes DML which prevents HTTP callouts
                    return existingAccounts[0];
                }

                // Create new Person Account with complete address
                Account newAccount = new Account();
                newAccount.RecordTypeId = personAcctRecordTypeId;
                newAccount.FirstName = request.firstName;
                newAccount.LastName = request.lastName;
                newAccount.PersonEmail = request.email;
                newAccount.Phone = request.phone;

                // Complete billing address (all fields)
                newAccount.BillingStreet = request.street + (String.isNotBlank(request.street2) ? '\n' + request.street2 : '');
                newAccount.BillingCity = request.city;
                newAccount.BillingState = request.state;
                newAccount.BillingPostalCode = request.zipCode;
                newAccount.BillingCountry = 'United States'; // Default to US

                // Complete shipping address (mirror billing)
                newAccount.ShippingStreet = newAccount.BillingStreet;
                newAccount.ShippingCity = newAccount.BillingCity;
                newAccount.ShippingState = newAccount.BillingState;
                newAccount.ShippingPostalCode = newAccount.BillingPostalCode;
                newAccount.ShippingCountry = newAccount.BillingCountry;

                // Set Corporate Account field to fix RLM processing
                try {
                    newAccount.put('Corporate_Account__c', '001KZ00000GPqwNYAT');
                    System.debug('Set Corporate_Account__c on new Person Account');
                } catch (Exception e) {
                    System.debug('Warning: Could not set Corporate_Account__c: ' + e.getMessage());
                    // Continue anyway - field might not exist
                }

                insert newAccount;
                System.debug('Created new Person Account: ' + newAccount.Id);

                // Re-query to get all fields including auto-populated Person Account fields
                return [
                    SELECT Id, IsPersonAccount, FirstName, LastName, PersonEmail,
                           BillingStreet, BillingCity, BillingState, BillingPostalCode, BillingCountry
                    FROM Account
                    WHERE Id = :newAccount.Id
                    LIMIT 1
                ];
            } else {
                // Person Accounts not enabled - fall back to Business Account
                System.debug('Person Accounts not enabled - using Business Account');

                // Check if Business Account exists by name
                List<Account> existingAccounts = [
                    SELECT Id, Name, BillingStreet, BillingCity, BillingState, BillingPostalCode
                    FROM Account
                    WHERE Name = :(request.firstName + ' ' + request.lastName)
                    AND IsPersonAccount = false
                    LIMIT 1
                ];

                if (!existingAccounts.isEmpty()) {
                    System.debug('Found existing Business Account: ' + existingAccounts[0].Id);
                    // Don't update existing accounts - causes DML which prevents HTTP callouts
                    return existingAccounts[0];
                }

                // Create new Business Account with complete address
                Account newAccount = new Account();
                newAccount.Name = request.firstName + ' ' + request.lastName;
                newAccount.Phone = request.phone;

                // Complete billing address (all fields)
                newAccount.BillingStreet = request.street + (String.isNotBlank(request.street2) ? '\n' + request.street2 : '');
                newAccount.BillingCity = request.city;
                newAccount.BillingState = request.state;
                newAccount.BillingPostalCode = request.zipCode;
                newAccount.BillingCountry = 'United States'; // Default to US

                // Complete shipping address (mirror billing)
                newAccount.ShippingStreet = newAccount.BillingStreet;
                newAccount.ShippingCity = newAccount.BillingCity;
                newAccount.ShippingState = newAccount.BillingState;
                newAccount.ShippingPostalCode = newAccount.BillingPostalCode;
                newAccount.ShippingCountry = newAccount.BillingCountry;

                // Set Corporate Account field to fix RLM processing
                try {
                    newAccount.put('Corporate_Account__c', '001KZ00000GPqwNYAT');
                    System.debug('Set Corporate_Account__c on new Business Account');
                } catch (Exception e) {
                    System.debug('Warning: Could not set Corporate_Account__c: ' + e.getMessage());
                    // Continue anyway - field might not exist
                }

                insert newAccount;
                System.debug('Created new Business Account: ' + newAccount.Id);

                // Re-query to get all fields
                return [
                    SELECT Id, Name, BillingStreet, BillingCity, BillingState, BillingPostalCode
                    FROM Account
                    WHERE Id = :newAccount.Id
                    LIMIT 1
                ];
            }
        } catch (Exception e) {
            System.debug('Error creating Account: ' + e.getMessage());
            System.debug('Stack: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to create member account: ' + e.getMessage());
        }
    }

    /**
     * Find or create contact (handles both Person Accounts and Business Accounts)
     */
    private static Contact findOrCreateContact(Id accountId, OrderRequest request) {
        try {
            // Check if this is a Person Account
            Account acct = [
                SELECT Id, IsPersonAccount, PersonContactId
                FROM Account
                WHERE Id = :accountId
                LIMIT 1
            ];

            // For Person Accounts, return the auto-created PersonContact
            if (acct.IsPersonAccount && acct.PersonContactId != null) {
                Contact personContact = [
                    SELECT Id, FirstName, LastName, Email
                    FROM Contact
                    WHERE Id = :acct.PersonContactId
                    LIMIT 1
                ];
                System.debug('Using Person Account Contact: ' + personContact.Id);
                return personContact;
            }

            // For Business Accounts, check if contact exists
            List<Contact> existingContacts = [
                SELECT Id, FirstName, LastName, Email
                FROM Contact
                WHERE AccountId = :accountId
                AND IsPersonAccount = false
                LIMIT 1
            ];

            if (!existingContacts.isEmpty()) {
                System.debug('Found existing contact: ' + existingContacts[0].Id);
                return existingContacts[0];
            }

            // Create new contact for Business Account
            Contact newContact = new Contact();
            newContact.AccountId = accountId;
            newContact.FirstName = request.firstName;
            newContact.LastName = request.lastName;
            newContact.Email = request.email;
            newContact.Phone = request.phone;
            newContact.Birthdate = request.birthDate;
            newContact.MailingStreet = request.street;
            newContact.MailingCity = request.city;
            newContact.MailingState = request.state;
            newContact.MailingPostalCode = request.zipCode;

            insert newContact;
            System.debug('Created new contact: ' + newContact.Id);
            return newContact;
        } catch (Exception e) {
            System.debug('Error creating contact: ' + e.getMessage());
            throw new AuraHandledException('Failed to create contact: ' + e.getMessage());
        }
    }

    /**
     * Get products for the order based on tier and add-ons
     */
    private static Map<String, Product2> getProductsForOrder(OrderRequest request) {
        Map<String, Product2> productMap = new Map<String, Product2>();

        // Build list of product codes we need
        List<String> productCodes = new List<String>();

        // Map tier names to product codes
        String membershipCode = getTierProductCode(request.tierName);
        if (membershipCode != null) {
            productCodes.add(membershipCode);
        }

        // Add initiation fee product code (if applicable)
        String initiationCode = getInitiationProductCode(request.tierName);
        if (initiationCode != null && request.initiationFee != null && request.initiationFee > 0) {
            productCodes.add(initiationCode);
        }

        // Add add-on product codes
        if (request.addOns != null && !request.addOns.isEmpty()) {
            for (AddOnItem addon : request.addOns) {
                String addonCode = getAddOnProductCode(addon.id);
                if (addonCode != null) {
                    productCodes.add(addonCode);
                }
            }
        }

        System.debug('Looking for products with codes: ' + productCodes);

        // Query all products we need
        List<Product2> products = [
            SELECT Id, Name, ProductCode, Family
            FROM Product2
            WHERE ProductCode IN :productCodes
            AND IsActive = true
        ];

        // Build map keyed by product code
        for (Product2 product : products) {
            productMap.put(product.ProductCode, product);
            System.debug('Found product: ' + product.Name + ' (' + product.ProductCode + ')');
        }

        return productMap;
    }

    /**
     * Map tier name to product code
     */
    private static String getTierProductCode(String tierName) {
        if (tierName == null) return null;

        String lowerTier = tierName.toLowerCase();
        if (lowerTier.contains('select') && !lowerTier.contains('all access')) {
            return 'EQ_SELECT_V2';
        } else if (lowerTier.contains('all access')) {
            return 'EQ_ALL_ACCESS_V2';
        } else if (lowerTier.contains('destination') && lowerTier.contains('hy')) {
            return 'EQ_DEST_HY_V2';
        } else if (lowerTier.contains('destination')) {
            return 'EQ_DESTINATION_V2';
        }
        return null;
    }

    /**
     * Map tier name to initiation fee product code
     */
    private static String getInitiationProductCode(String tierName) {
        if (tierName == null) return null;

        String lowerTier = tierName.toLowerCase();
        if (lowerTier.contains('select') && !lowerTier.contains('all access')) {
            return 'EQ_SELECT_INIT_V2';
        } else if (lowerTier.contains('all access')) {
            return 'EQ_AA_INIT_V2';
        } else if (lowerTier.contains('destination') && !lowerTier.contains('hy')) {
            return 'EQ_DEST_INIT_V2';
        } else if (lowerTier.contains('hy')) {
            return null; // No initiation fee for Destination + HY
        }
        return null;
    }

    /**
     * Map add-on ID to product code
     */
    private static String getAddOnProductCode(String addonId) {
        if (addonId == null) return null;

        if (addonId == 'family') {
            return 'EQ_FAMILY_V2';
        } else if (addonId == 'pt-6') {
            return 'EQ_PT_6_V2';
        } else if (addonId == 'pt-12') {
            return 'EQ_PT_12_V2';
        } else if (addonId == 'digital') {
            return 'EQ_DIGITAL_V2';
        }
        return null;
    }

    /**
     * Create order directly using DML (no HTTP callout)
     * This creates Order, OrderAction, AppUsageAssignment, and OrderItems
     */
    private static String createOrderDirectly(Id accountId, Id contactId, Map<String, Product2> productMap, OrderRequest request) {
        try {
            System.debug('=== createOrderDirectly START ===');
            System.debug('Account: ' + accountId);
            System.debug('Contact: ' + contactId);
            System.debug('Products: ' + productMap.keySet());

            Id pricebookId = getStandardPricebookId();
            System.debug('Pricebook: ' + pricebookId);

            // Get pricebook entries for all products
            Set<Id> productIds = new Set<Id>();
            for (Product2 product : productMap.values()) {
                productIds.add(product.Id);
            }

            Map<Id, PricebookEntry> pbeMap = new Map<Id, PricebookEntry>();
            for (PricebookEntry pbe : [
                SELECT Id, Product2Id, UnitPrice, ProductSellingModelId
                FROM PricebookEntry
                WHERE Product2Id IN :productIds
                AND Pricebook2Id = :pricebookId
                AND IsActive = true
            ]) {
                pbeMap.put(pbe.Product2Id, pbe);
            }

            System.debug('Found ' + pbeMap.size() + ' pricebook entries');

            // Step 1: Create Order with Customer Information
            Order newOrder = new Order();
            newOrder.AccountId = accountId;
            newOrder.EffectiveDate = Date.today();
            newOrder.Status = 'Draft';
            newOrder.Pricebook2Id = pricebookId;

            // Set Bill To and Ship To contacts
            newOrder.BillToContactId = contactId;
            newOrder.ShipToContactId = contactId;

            // Set Billing Address
            newOrder.BillingStreet = request.street + (String.isNotBlank(request.street2) ? '\n' + request.street2 : '');
            newOrder.BillingCity = request.city;
            newOrder.BillingState = request.state;
            newOrder.BillingPostalCode = request.zipCode;
            newOrder.BillingCountry = 'United States';

            // Set Shipping Address (same as billing)
            newOrder.ShippingStreet = newOrder.BillingStreet;
            newOrder.ShippingCity = newOrder.BillingCity;
            newOrder.ShippingState = newOrder.BillingState;
            newOrder.ShippingPostalCode = newOrder.BillingPostalCode;
            newOrder.ShippingCountry = newOrder.BillingCountry;

            insert newOrder;
            System.debug('✅ Order created: ' + newOrder.Id);

            // Step 2: Create OrderAction
            OrderAction orderAction = new OrderAction();
            orderAction.OrderId = newOrder.Id;
            orderAction.Type = 'Add';
            insert orderAction;
            System.debug('✅ OrderAction created: ' + orderAction.Id);

            // Step 3: Create AppUsageAssignment for RLM
            AppUsageAssignment appUsage = new AppUsageAssignment();
            appUsage.RecordId = newOrder.Id;
            appUsage.AppUsageType = 'RevenueLifecycleManagement';
            insert appUsage;
            System.debug('✅ AppUsageAssignment created: ' + appUsage.Id);

            // Step 4: Create OrderItems
            List<OrderItem> orderItems = new List<OrderItem>();

            // Add membership product
            String membershipCode = getTierProductCode(request.tierName);
            if (membershipCode != null && productMap.containsKey(membershipCode)) {
                Product2 membershipProduct = productMap.get(membershipCode);
                if (pbeMap.containsKey(membershipProduct.Id)) {
                    PricebookEntry pbe = pbeMap.get(membershipProduct.Id);

                    OrderItem item = new OrderItem();
                    item.OrderId = newOrder.Id;
                    item.OrderActionId = orderAction.Id;
                    item.Product2Id = membershipProduct.Id;
                    item.PricebookEntryId = pbe.Id;
                    item.Quantity = 1;
                    item.UnitPrice = pbe.UnitPrice;
                    item.ListPrice = pbe.UnitPrice;
                    item.ServiceDate = Date.today();
                    item.PeriodBoundary = 'Anniversary';
                    item.BillingFrequency2 = 'Monthly';
                    orderItems.add(item);
                    System.debug('Added membership: ' + membershipProduct.Name);
                }
            }

            // Add initiation fee (if applicable)
            String initiationCode = getInitiationProductCode(request.tierName);
            if (initiationCode != null && productMap.containsKey(initiationCode)) {
                Product2 initiationProduct = productMap.get(initiationCode);
                if (pbeMap.containsKey(initiationProduct.Id)) {
                    PricebookEntry pbe = pbeMap.get(initiationProduct.Id);

                    OrderItem item = new OrderItem();
                    item.OrderId = newOrder.Id;
                    item.OrderActionId = orderAction.Id;
                    item.Product2Id = initiationProduct.Id;
                    item.PricebookEntryId = pbe.Id;
                    item.Quantity = 1;
                    item.UnitPrice = pbe.UnitPrice;
                    item.ListPrice = pbe.UnitPrice;
                    orderItems.add(item);
                    System.debug('Added initiation fee: ' + initiationProduct.Name);
                }
            }

            // Add add-ons
            if (request.addOns != null && !request.addOns.isEmpty()) {
                for (AddOnItem addon : request.addOns) {
                    String addonCode = getAddOnProductCode(addon.id);
                    if (addonCode != null && productMap.containsKey(addonCode)) {
                        Product2 addonProduct = productMap.get(addonCode);
                        if (pbeMap.containsKey(addonProduct.Id)) {
                            PricebookEntry pbe = pbeMap.get(addonProduct.Id);

                            OrderItem item = new OrderItem();
                            item.OrderId = newOrder.Id;
                            item.OrderActionId = orderAction.Id;
                            item.Product2Id = addonProduct.Id;
                            item.PricebookEntryId = pbe.Id;
                            item.Quantity = 1;
                            item.UnitPrice = pbe.UnitPrice;
                            item.ListPrice = pbe.UnitPrice;

                            // Set serviceDate for recurring add-ons
                            if (!addonCode.contains('PT_')) {
                                item.ServiceDate = Date.today();
                                item.PeriodBoundary = 'Anniversary';
                                item.BillingFrequency2 = 'Monthly';
                            }

                            orderItems.add(item);
                            System.debug('Added add-on: ' + addonProduct.Name);
                        }
                    }
                }
            }

            if (orderItems.isEmpty()) {
                throw new AuraHandledException('No order items could be created');
            }

            insert orderItems;
            System.debug('✅ Created ' + orderItems.size() + ' order items');

            System.debug('=== createOrderDirectly COMPLETE ===');
            return newOrder.Id;

        } catch (Exception e) {
            System.debug('❌ Error in createOrderDirectly');
            System.debug('   Message: ' + e.getMessage());
            System.debug('   Type: ' + e.getTypeName());
            System.debug('   Line: ' + e.getLineNumber());
            System.debug('   Stack: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to create order: ' + e.getMessage());
        }
    }

    /**
     * Create order using new CommerceOrders.PlaceOrderExecutor API (no HTTP callout!)
     * This uses the proven PlaceSalesTransactionFlowAction.addProductsToOrder method
     */
    private static String createOrderWithCommerceOrdersAPI(Id accountId, Id contactId, Map<String, Product2> productMap, OrderRequest request) {
        try {
            System.debug('=== createOrderWithCommerceOrdersAPI START ===');

            Id pricebookId = getStandardPricebookId();

            // Step 1: Create Order (simple DML)
            Order newOrder = new Order();
            newOrder.AccountId = accountId;
            newOrder.EffectiveDate = Date.today();
            newOrder.Status = 'Draft';
            newOrder.Pricebook2Id = pricebookId;
            newOrder.BillToContactId = contactId;
            newOrder.ShipToContactId = contactId;
            newOrder.BillingStreet = request.street + (String.isNotBlank(request.street2) ? '\n' + request.street2 : '');
            newOrder.BillingCity = request.city;
            newOrder.BillingState = request.state;
            newOrder.BillingPostalCode = request.zipCode;
            newOrder.BillingCountry = 'United States';
            newOrder.ShippingStreet = newOrder.BillingStreet;
            newOrder.ShippingCity = newOrder.BillingCity;
            newOrder.ShippingState = newOrder.BillingState;
            newOrder.ShippingPostalCode = newOrder.BillingPostalCode;
            newOrder.ShippingCountry = newOrder.BillingCountry;

            insert newOrder;
            System.debug('✅ Order created: ' + newOrder.Id);

            // Step 2: Get PricebookEntry IDs for selected products
            Set<Id> productIds = new Set<Id>();
            for (Product2 product : productMap.values()) {
                productIds.add(product.Id);
            }

            Map<Id, PricebookEntry> pbeMap = new Map<Id, PricebookEntry>();
            for (PricebookEntry pbe : [
                SELECT Id, Product2Id, UnitPrice
                FROM PricebookEntry
                WHERE Product2Id IN :productIds
                AND Pricebook2Id = :pricebookId
                AND IsActive = true
            ]) {
                pbeMap.put(pbe.Product2Id, pbe);
            }

            // Step 3: Build list of PricebookEntry IDs for the checkout selections
            List<String> pricebookEntryIds = new List<String>();

            // Add membership
            String membershipCode = getTierProductCode(request.tierName);
            if (membershipCode != null && productMap.containsKey(membershipCode)) {
                Product2 membershipProduct = productMap.get(membershipCode);
                if (pbeMap.containsKey(membershipProduct.Id)) {
                    pricebookEntryIds.add(pbeMap.get(membershipProduct.Id).Id);
                    System.debug('Added membership PBE: ' + membershipProduct.Name);
                }
            }

            // Add initiation fee
            String initiationCode = getInitiationProductCode(request.tierName);
            if (initiationCode != null && productMap.containsKey(initiationCode)) {
                Product2 initiationProduct = productMap.get(initiationCode);
                if (pbeMap.containsKey(initiationProduct.Id)) {
                    pricebookEntryIds.add(pbeMap.get(initiationProduct.Id).Id);
                    System.debug('Added initiation fee PBE: ' + initiationProduct.Name);
                }
            }

            // Add add-ons
            if (request.addOns != null && !request.addOns.isEmpty()) {
                for (AddOnItem addon : request.addOns) {
                    String addonCode = getAddOnProductCode(addon.id);
                    if (addonCode != null && productMap.containsKey(addonCode)) {
                        Product2 addonProduct = productMap.get(addonCode);
                        if (pbeMap.containsKey(addonProduct.Id)) {
                            pricebookEntryIds.add(pbeMap.get(addonProduct.Id).Id);
                            System.debug('Added add-on PBE: ' + addonProduct.Name);
                        }
                    }
                }
            }

            System.debug('Total PricebookEntry IDs to add: ' + pricebookEntryIds.size());

            // Step 4: Call our proven addProductsToOrder method (quantity = 1, subscription fields auto-set)
            PlaceSalesTransactionFlowAction.Result result =
                PlaceSalesTransactionFlowAction.addProductsToOrder(newOrder.Id, pricebookEntryIds);

            if (!result.success) {
                throw new AuraHandledException('Failed to add products to order: ' + result.errorMessage);
            }

            System.debug('✅ Products added successfully via CommerceOrders API');

            // Step 5: Attempt to activate the Order to trigger assetization
            // Note: RLM Orders require tax calculation before activation
            try {
                System.debug('🚀 Attempting to activate Order...');
                Order orderToActivate = [SELECT Id, Status FROM Order WHERE Id = :newOrder.Id LIMIT 1];
                orderToActivate.Status = 'Activated';
                update orderToActivate;
                System.debug('✅ Order activated: ' + orderToActivate.Id);
            } catch (DmlException e) {
                // Tax calculation may be required - this is expected for RLM Orders
                if (e.getMessage().contains('Tax Calculation') || e.getMessage().contains('FAILED_ACTIVATION')) {
                    System.debug('⏳ Order created but not activated - tax calculation required');
                    System.debug('   Order will be activated via Flow/Process after tax calculation');
                    System.debug('   Error: ' + e.getMessage());
                    // Don't throw - Order was created successfully
                } else {
                    // Unexpected error - rethrow
                    throw e;
                }
            }

            System.debug('=== createOrderWithCommerceOrdersAPI COMPLETE ===');

            return newOrder.Id;

        } catch (Exception e) {
            System.debug('❌ Error in createOrderWithCommerceOrdersAPI');
            System.debug('   Message: ' + e.getMessage());
            System.debug('   Stack: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to create order: ' + e.getMessage());
        }
    }

    /**
     * Create order using RCA PlaceOrder API (OLD METHOD - keeping for reference)
     * This is the proper way to create RCA orders that will assetize correctly
     * Reference: https://github.com/bgaldino/rlm-base-dev/tree/main/postman
     *
     * Returns Order ID on success, or throws AuraHandledException with detailed error message
     */
    private static String createOrderWithRCAPlaceOrderAPI(Id accountId, Id contactId, Map<String, Product2> productMap, OrderRequest request) {
        try {
            System.debug('=== createOrderWithRCAPlaceOrderAPI START ===');
            System.debug('Creating RCA order using Commerce PlaceOrder API');
            System.debug('Account: ' + accountId);
            System.debug('Contact: ' + contactId);
            System.debug('TierName: ' + request.tierName);
            System.debug('Initiation Fee: ' + request.initiationFee);
            System.debug('Products in map: ' + productMap.keySet());
            System.debug('Product count: ' + productMap.size());

            Id pricebookId = getStandardPricebookId();
            System.debug('Using pricebook: ' + pricebookId);

            if (pricebookId == null) {
                throw new AuraHandledException('Cannot find Standard Pricebook');
            }

            // Get all product IDs for pricebook entry lookup
            Set<Id> productIds = new Set<Id>();
            for (Product2 product : productMap.values()) {
                productIds.add(product.Id);
            }

            // Get all pricebook entries (these have ProductSellingModelId)
            Map<Id, PricebookEntry> pbeMap = new Map<Id, PricebookEntry>();
            for (PricebookEntry pbe : [
                SELECT Id, Product2Id, UnitPrice, ProductSellingModelId
                FROM PricebookEntry
                WHERE Product2Id IN :productIds
                AND Pricebook2Id = :pricebookId
                AND IsActive = true
            ]) {
                pbeMap.put(pbe.Product2Id, pbe);
            }

            System.debug('Found ' + pbeMap.size() + ' pricebook entries with PSM');

            // Build order items for PlaceOrder API
            List<RCAPlaceOrderService.OrderItemRequest> orderItems = new List<RCAPlaceOrderService.OrderItemRequest>();

            // Add membership product
            String membershipCode = getTierProductCode(request.tierName);
            System.debug('Membership code for "' + request.tierName + '": ' + membershipCode);

            if (membershipCode == null) {
                throw new AuraHandledException('Invalid membership tier: "' + request.tierName + '". Please select a valid tier.');
            }

            if (!productMap.containsKey(membershipCode)) {
                throw new AuraHandledException('Membership product not found: ' + membershipCode + '. Available products: ' + productMap.keySet());
            }

            Product2 membershipProduct = productMap.get(membershipCode);
            if (!pbeMap.containsKey(membershipProduct.Id)) {
                throw new AuraHandledException('No pricebook entry found for membership: ' + membershipProduct.Name + '. Please contact support.');
            }

            PricebookEntry membershipPbe = pbeMap.get(membershipProduct.Id);
            RCAPlaceOrderService.OrderItemRequest membershipItem = new RCAPlaceOrderService.OrderItemRequest();
            membershipItem.productId = membershipProduct.Id;
            membershipItem.pricebookEntryId = membershipPbe.Id;
            membershipItem.quantity = 1;
            membershipItem.unitPrice = membershipPbe.UnitPrice;
            membershipItem.listPrice = membershipPbe.UnitPrice;
            membershipItem.serviceDate = Date.today();  // Start subscription today (Evergreen - no end date)
            orderItems.add(membershipItem);
            System.debug('Added membership: ' + membershipProduct.Name);

            // Add initiation fee (if applicable)
            String initiationCode = getInitiationProductCode(request.tierName);
            if (initiationCode != null && productMap.containsKey(initiationCode)) {
                Product2 initiationProduct = productMap.get(initiationCode);
                if (pbeMap.containsKey(initiationProduct.Id)) {
                    PricebookEntry initiationPbe = pbeMap.get(initiationProduct.Id);
                    RCAPlaceOrderService.OrderItemRequest initiationItem = new RCAPlaceOrderService.OrderItemRequest();
                    initiationItem.productId = initiationProduct.Id;
                    initiationItem.pricebookEntryId = initiationPbe.Id;
                    initiationItem.quantity = 1;
                    initiationItem.unitPrice = initiationPbe.UnitPrice;
                    initiationItem.listPrice = initiationPbe.UnitPrice;
                    orderItems.add(initiationItem);
                    System.debug('Added initiation fee: ' + initiationProduct.Name);
                }
            }

            // Add add-ons
            if (request.addOns != null && !request.addOns.isEmpty()) {
                for (AddOnItem addon : request.addOns) {
                    String addonCode = getAddOnProductCode(addon.id);
                    if (addonCode != null && productMap.containsKey(addonCode)) {
                        Product2 addonProduct = productMap.get(addonCode);
                        if (pbeMap.containsKey(addonProduct.Id)) {
                            PricebookEntry addonPbe = pbeMap.get(addonProduct.Id);
                            RCAPlaceOrderService.OrderItemRequest addonItem = new RCAPlaceOrderService.OrderItemRequest();
                            addonItem.productId = addonProduct.Id;
                            addonItem.pricebookEntryId = addonPbe.Id;
                            addonItem.quantity = 1;
                            addonItem.unitPrice = addonPbe.UnitPrice;
                            addonItem.listPrice = addonPbe.UnitPrice;
                            // Set serviceDate for recurring add-ons (not one-time training)
                            // Evergreen products have no end date
                            if (!addonCode.contains('PT_')) {
                                addonItem.serviceDate = Date.today();
                            }
                            orderItems.add(addonItem);
                            System.debug('Added add-on: ' + addonProduct.Name);
                        }
                    }
                }
            }

            if (orderItems.isEmpty()) {
                throw new AuraHandledException('No order items could be created. Check product and pricebook setup.');
            }

            // Call RCA PlaceOrder API synchronously
            // This creates Order + OrderAction + AppUsageAssignment + OrderItems in one transaction
            System.debug('About to call placeOrderSync with ' + orderItems.size() + ' items');
            RCAPlaceOrderService.PlaceOrderResult result = RCAPlaceOrderService.placeOrderSync(
                accountId,
                contactId,
                pricebookId,
                orderItems,
                Date.today()
            );
            System.debug('placeOrderSync returned. Success: ' + result.success);

            if (!result.success) {
                System.debug('❌ PlaceOrder API returned success=false');
                System.debug('   result.errorMessage: "' + result.errorMessage + '"');
                System.debug('   result.statusCode: ' + result.statusCode);
                System.debug('   result.orderId: ' + result.orderId);

                String errorMsg = 'PlaceOrder API failed: ' + result.errorMessage;
                System.debug('   Constructed error message: "' + errorMsg + '"');

                // If error is about Corporate_Account__c, provide helpful message
                if (result.errorMessage != null && result.errorMessage.contains('Corporate_Account__c')) {
                    errorMsg = 'Order creation blocked by RLM configuration issue. ' +
                              'Please contact your Salesforce admin to remove Corporate_Account__c ' +
                              'field references from RLM Object Mappings or Workflows. ' +
                              'Error: ' + result.errorMessage;
                }

                System.debug('   About to throw AuraHandledException with message: "' + errorMsg + '"');

                // CRITICAL DEBUG: Output the full result to debug logs
                System.debug('   ===== FULL PLACEORDER RESULT =====');
                System.debug('   ' + JSON.serializePretty(result));
                System.debug('   ===== END FULL RESULT =====');

                throw new AuraHandledException(errorMsg);
            }

            System.debug('✅ Order created via PlaceOrder API: ' + result.orderId);
            return result.orderId;

        } catch (Exception e) {
            System.debug('❌ Error in createOrderWithRCAPlaceOrderAPI');
            System.debug('   Message: "' + e.getMessage() + '"');
            System.debug('   Type: ' + e.getTypeName());
            System.debug('   Line: ' + e.getLineNumber());
            System.debug('   Stack: ' + e.getStackTraceString());
            System.debug('   Cause: ' + e.getCause());

            // Build detailed error message
            String detailedError = '';

            // Try to get the actual error message
            if (String.isNotBlank(e.getMessage())) {
                detailedError = e.getMessage();
            } else if (e.getCause() != null && String.isNotBlank(e.getCause().getMessage())) {
                detailedError = 'Caused by: ' + e.getCause().getMessage();
            } else {
                // No message available, describe the error
                detailedError = 'Order creation failed with ' + e.getTypeName() + ' at line ' + e.getLineNumber();
            }

            System.debug('   Final error message: "' + detailedError + '"');

            AuraHandledException auraEx = new AuraHandledException(detailedError);
            auraEx.setMessage(detailedError);
            throw auraEx;
        }
    }

    /**
     * Process payment (mock implementation)
     */
    private static String processPayment(Id accountId, String orderId, OrderRequest request) {
        // Mock payment processing
        // In production, this would integrate with Stripe, Authorize.net, etc.

        String transactionId = 'TXN-' + String.valueOf(System.currentTimeMillis()).substring(0, 10);

        // Create payment record (if Payment object exists in your org)
        // For now, just return mock transaction ID

        return transactionId;
    }

    /**
     * Generate human-readable order number
     */
    private static String generateOrderNumber(String orderId) {
        return 'EQ-' + orderId.substring(0, 8).toUpperCase();
    }

    /**
     * Get Person Account Record Type ID
     */
    private static Id getPersonAccountRecordTypeId() {
        try {
            RecordType rt = [
                SELECT Id
                FROM RecordType
                WHERE SObjectType = 'Account'
                AND IsPersonType = true
                LIMIT 1
            ];
            return rt.Id;
        } catch (Exception e) {
            return null; // No person account record type
        }
    }

    /**
     * Get Standard Pricebook ID
     */
    private static Id getStandardPricebookId() {
        return Test.isRunningTest() ? Test.getStandardPricebookId() :
            [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
    }

    // ==================== WRAPPER CLASSES ====================

    public class OrderRequest {
        @AuraEnabled public String firstName;
        @AuraEnabled public String lastName;
        @AuraEnabled public String email;
        @AuraEnabled public String phone;
        @AuraEnabled public Date birthDate;
        @AuraEnabled public String street;
        @AuraEnabled public String street2;
        @AuraEnabled public String city;
        @AuraEnabled public String state;
        @AuraEnabled public String zipCode;
        @AuraEnabled public String cardholderName;
        @AuraEnabled public String cardNumber;
        @AuraEnabled public String expirationDate;
        @AuraEnabled public String cvv;
        @AuraEnabled public String tierName;
        @AuraEnabled public String homeClub;
        @AuraEnabled public Decimal monthlyPrice;
        @AuraEnabled public Decimal initiationFee;
        @AuraEnabled public List<AddOnItem> addOns;
        @AuraEnabled public String promoCode;
        @AuraEnabled public Decimal totalMonthly;
        @AuraEnabled public Decimal totalDueToday;
    }

    public class AddOnItem {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public Decimal price;
    }

    public class OrderResult {
        @AuraEnabled public Boolean success;
        @AuraEnabled public String orderId;
        @AuraEnabled public String orderNumber;
        @AuraEnabled public String transactionId;
        @AuraEnabled public String accountId;
        @AuraEnabled public String contactId;
        @AuraEnabled public String message;
    }
}
