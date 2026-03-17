import { LightningElement, track } from 'lwc';
import createMembershipOrder from '@salesforce/apex/MembershipOrderService.createMembershipOrder';

export default class OrderTestPage extends LightningElement {
    @track result = null;
    @track error = null;
    @track loading = false;

    handleTestOrder() {
        this.loading = true;
        this.result = null;
        this.error = null;

        const orderRequest = {
            firstName: 'TestUI',
            lastName: 'Member',
            email: 'testui' + Date.now() + '@equinox.test',
            phone: '5551234567',
            birthDate: '1990-01-01',
            street: '123 Madison Avenue',
            street2: '',
            city: 'New York',
            state: 'NY',
            zipCode: '10016',
            cardholderName: 'TestUI Member',
            cardNumber: '4111111111111111',
            expirationDate: '12/28',
            cvv: '123',
            tierName: 'All Access',
            homeClub: 'Madison Square',
            monthlyPrice: 295,
            initiationFee: 500,
            addOns: [],
            promoCode: '',
            totalMonthly: 295,
            totalDueToday: 795
        };

        createMembershipOrder({ requestJson: JSON.stringify(orderRequest) })
            .then(result => {
                this.loading = false;
                this.result = result;
                console.log('Success:', result);
            })
            .catch(error => {
                this.loading = false;
                this.error = error;
                console.error('=== FULL ERROR OBJECT ===');
                console.error('Error:', error);
                console.error('Error body:', error.body);
                console.error('Error message:', error.body ? error.body.message : 'Unknown');
                console.error('Error stackTrace:', error.body ? error.body.stackTrace : 'None');
                console.error('Error exceptionType:', error.body ? error.body.exceptionType : 'None');
                console.error('Error statusCode:', error.status);
                console.error('Full error string:', JSON.stringify(error, null, 2));
            });
    }

    get hasResult() {
        return this.result !== null;
    }

    get hasError() {
        return this.error !== null;
    }

    get errorMessage() {
        if (!this.error) return '';
        if (this.error.body && this.error.body.message) {
            return this.error.body.message;
        }
        if (this.error.message) {
            return this.error.message;
        }
        return 'Unknown error - check console';
    }

    get errorDetails() {
        if (!this.error) return '';

        let details = '';
        if (this.error.body) {
            details += 'Body:\n' + JSON.stringify(this.error.body, null, 2) + '\n\n';
        }
        if (this.error.message) {
            details += 'Message: ' + this.error.message + '\n\n';
        }
        if (this.error.status) {
            details += 'Status: ' + this.error.status + '\n\n';
        }
        details += 'Full Error:\n' + JSON.stringify(this.error, null, 2);

        return details;
    }
}
