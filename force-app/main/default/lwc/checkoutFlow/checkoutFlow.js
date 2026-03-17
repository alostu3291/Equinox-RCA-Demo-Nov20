import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createMembershipOrder from '@salesforce/apex/MembershipOrderService.createMembershipOrder';

export default class CheckoutFlow extends NavigationMixin(LightningElement) {
    // Cart details passed from parent
    @api membershipTier = '';
    @api homeClub = '';
    @api monthlyPrice = 0;
    @api initiationFee = 0;
    @api addOns = [];
    @api promoCode = '';
    @api totalMonthly = 0;
    @api totalDueToday = 0;

    // Personal Information (defaulted with test data)
    @track firstName = 'Test';
    @track lastName = 'Member';
    @track email = 'testmember@equinox.test';
    @track phone = '(555) 123-4567';
    @track birthDate = '1990-01-01';

    // Billing Address (defaulted with test data)
    @track street = '123 Madison Avenue';
    @track street2 = '';
    @track city = 'New York';
    @track state = 'NY';
    @track zipCode = '10016';

    // Payment Information (defaulted with test data)
    @track cardholderName = 'Test Member';
    @track cardNumber = '4111 1111 1111 1111';
    @track expirationDate = '12/28';
    @track cvv = '123';

    // Agreement checkboxes (defaulted to checked)
    @track agreeToTerms = true;
    @track agreeToRecurring = true;

    // Order confirmation
    @track orderConfirmed = false;
    @track orderNumber = '';
    @track accountId = '';
    @track createdOrderId = '';

    // ==================== EVENT HANDLERS ====================

    handleFirstNameChange(event) {
        this.firstName = event.detail.value;
    }

    handleLastNameChange(event) {
        this.lastName = event.detail.value;
    }

    handleEmailChange(event) {
        this.email = event.detail.value;
    }

    handlePhoneChange(event) {
        this.phone = this.formatPhoneNumber(event.detail.value);
    }

    handleBirthDateChange(event) {
        this.birthDate = event.detail.value;
    }

    handleStreetChange(event) {
        this.street = event.detail.value;
    }

    handleStreet2Change(event) {
        this.street2 = event.detail.value;
    }

    handleCityChange(event) {
        this.city = event.detail.value;
    }

    handleStateChange(event) {
        this.state = event.detail.value;
    }

    handleZipCodeChange(event) {
        this.zipCode = event.detail.value;
    }

    handleCardholderNameChange(event) {
        this.cardholderName = event.detail.value;
    }

    handleCardNumberChange(event) {
        this.cardNumber = this.formatCardNumber(event.detail.value);
    }

    handleExpirationDateChange(event) {
        this.expirationDate = this.formatExpirationDate(event.detail.value);
    }

    handleCvvChange(event) {
        this.cvv = event.detail.value.replace(/\D/g, '');
    }

    handleTermsChange(event) {
        this.agreeToTerms = event.detail.checked;
    }

    handleRecurringChange(event) {
        this.agreeToRecurring = event.detail.checked;
    }

    handleCancel(event) {
        event.preventDefault();
        // Dispatch event to parent to go back
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleCompleteOrder() {
        // Validate form
        if (!this.validateForm()) {
            return;
        }

        // Mock order processing with a delay
        this.showInfo('Processing Order', 'Please wait while we process your order...');

        // Simulate API call delay
        setTimeout(() => {
            this.processOrder();
        }, 2000);
    }

    // ==================== VALIDATION & PROCESSING ====================

    validateForm() {
        // Check required fields
        if (!this.firstName || !this.lastName || !this.email || !this.phone || !this.birthDate) {
            this.showError('Incomplete Form', 'Please fill in all personal information fields');
            return false;
        }

        if (!this.street || !this.city || !this.state || !this.zipCode) {
            this.showError('Incomplete Form', 'Please fill in all billing address fields');
            return false;
        }

        if (!this.cardholderName || !this.cardNumber || !this.expirationDate || !this.cvv) {
            this.showError('Incomplete Form', 'Please fill in all payment information fields');
            return false;
        }

        // Validate email format
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        if (!emailRegex.test(this.email)) {
            this.showError('Invalid Email', 'Please enter a valid email address');
            return false;
        }

        // Validate card number (basic check - should be 16 digits)
        const cardDigits = this.cardNumber.replace(/\s/g, '');
        if (cardDigits.length < 15 || cardDigits.length > 16) {
            this.showError('Invalid Card', 'Please enter a valid card number');
            return false;
        }

        // Validate CVV (3-4 digits)
        if (this.cvv.length < 3 || this.cvv.length > 4) {
            this.showError('Invalid CVV', 'Please enter a valid CVV');
            return false;
        }

        // Check agreements
        if (!this.agreeToTerms || !this.agreeToRecurring) {
            this.showError('Agreement Required', 'Please agree to the terms and authorize recurring billing');
            return false;
        }

        return true;
    }

    processOrder() {
        // Build order request
        const orderRequest = {
            firstName: this.firstName,
            lastName: this.lastName,
            email: this.email,
            phone: this.phone,
            birthDate: this.birthDate,
            street: this.street,
            street2: this.street2,
            city: this.city,
            state: this.state,
            zipCode: this.zipCode,
            cardholderName: this.cardholderName,
            cardNumber: this.cardNumber,
            expirationDate: this.expirationDate,
            cvv: this.cvv,
            tierName: this.membershipTier,
            homeClub: this.homeClub,
            monthlyPrice: this.monthlyPrice,
            initiationFee: this.initiationFee,
            addOns: this.addOns,
            promoCode: this.promoCode,
            totalMonthly: this.totalMonthly,
            totalDueToday: this.totalDueToday
        };

        // Call Apex to create order
        createMembershipOrder({ requestJson: JSON.stringify(orderRequest) })
            .then(result => {
                if (result.success) {
                    // Set order details from response
                    this.orderNumber = result.orderNumber;
                    this.accountId = result.accountId;
                    this.createdOrderId = result.orderId;

                    // Show confirmation
                    this.orderConfirmed = true;

                    // Scroll to top
                    window.scrollTo({ top: 0, behavior: 'smooth' });

                    // Dispatch event to parent
                    this.dispatchEvent(new CustomEvent('ordercomplete', {
                        detail: {
                            orderNumber: this.orderNumber,
                            orderId: result.orderId,
                            firstName: this.firstName,
                            lastName: this.lastName,
                            email: this.email,
                            totalCharged: this.totalDueToday
                        }
                    }));
                } else {
                    this.showError('Order Failed', result.message);
                }
            })
            .catch(error => {
                console.error('=== FULL ORDER ERROR ===');
                console.error('Error object:', error);
                console.error('Error type:', typeof error);
                console.error('Error.body:', error.body);
                console.error('Error.body.message:', error.body ? error.body.message : 'N/A');
                console.error('Error.body.stackTrace:', error.body ? error.body.stackTrace : 'N/A');
                console.error('Error.message:', error.message);
                console.error('Full JSON:', JSON.stringify(error, null, 2));

                let errorMsg = this.getErrorMessage(error);

                // Add full error details to message
                if (error.body) {
                    errorMsg += '\n\nFull Error Details:\n' + JSON.stringify(error.body, null, 2);
                }

                this.showError('Order Error', errorMsg);
            });
    }

    getErrorMessage(error) {
        if (error && error.body && error.body.message) {
            return error.body.message;
        } else if (typeof error === 'string') {
            return error;
        }
        return 'An unexpected error occurred';
    }

    handleViewAccount() {
        // Navigate to the Account record
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.accountId,
                objectApiName: 'Account',
                actionName: 'view'
            }
        });
    }

    handleDownloadApp() {
        // For now, just show a message
        // In production, this would link to app stores
        this.showInfo('Download App', 'Visit equinox.com to download our mobile app from the App Store or Google Play');
    }

    // ==================== FORMATTERS ====================

    formatPhoneNumber(value) {
        // Remove all non-digits
        const digits = value.replace(/\D/g, '');

        // Format as (XXX) XXX-XXXX
        if (digits.length <= 3) {
            return digits;
        } else if (digits.length <= 6) {
            return `(${digits.slice(0, 3)}) ${digits.slice(3)}`;
        } else {
            return `(${digits.slice(0, 3)}) ${digits.slice(3, 6)}-${digits.slice(6, 10)}`;
        }
    }

    formatCardNumber(value) {
        // Remove all non-digits
        const digits = value.replace(/\D/g, '');

        // Format as XXXX XXXX XXXX XXXX
        const groups = digits.match(/.{1,4}/g) || [];
        return groups.join(' ').substring(0, 19);
    }

    formatExpirationDate(value) {
        // Remove all non-digits
        const digits = value.replace(/\D/g, '');

        // Format as MM/YY
        if (digits.length >= 2) {
            return `${digits.slice(0, 2)}/${digits.slice(2, 4)}`;
        }
        return digits;
    }

    // ==================== COMPUTED PROPERTIES ====================

    get hasAddOns() {
        return this.addOns && this.addOns.length > 0;
    }

    get promoApplied() {
        return this.promoCode && this.promoCode.length > 0;
    }

    get completeOrderDisabled() {
        return !this.firstName || !this.lastName || !this.email ||
               !this.cardNumber || !this.agreeToTerms || !this.agreeToRecurring;
    }

    // ==================== UTILITIES ====================

    showSuccess(title, message) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: 'success'
            })
        );
    }

    showInfo(title, message) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: 'info'
            })
        );
    }

    showError(title, message) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: 'error',
                mode: 'sticky'
            })
        );
    }
}
