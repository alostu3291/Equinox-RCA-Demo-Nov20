import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import getAccountMemberships from '@salesforce/apex/FreezeRequestWizardController.getAccountMemberships';
import createFreezeRequest from '@salesforce/apex/FreezeRequestWizardController.createFreezeRequest';

export default class FreezeRequestWizard extends LightningElement {
    @api recordId; // Account ID
    @track memberships = [];
    @track selectedAssetIds = [];
    @track startDate;
    @track endDate;
    @track reasonCategory = 'Personal';
    @track reasonNotes = '';
    @track error;
    @track isSubmitting = false;

    reasonOptions = [
        { label: 'Personal', value: 'Personal' },
        { label: 'Medical', value: 'Medical' },
        { label: 'Travel', value: 'Travel' },
        { label: 'Financial', value: 'Financial' },
        { label: 'Other', value: 'Other' }
    ];

    // Use @wire for cacheable method - more reliable
    @wire(getAccountMemberships, { accountId: '$recordId' })
    wiredMemberships({ error, data }) {
        if (data) {
            console.log('Assets loaded:', data.length);
            this.memberships = data.map(asset => {
                const label = `${asset.Product2?.Name || asset.Name} (Qty: ${asset.CurrentQuantity || 0})`;
                console.log('Asset:', label, 'ID:', asset.Id);
                return {
                    label: label,
                    value: asset.Id
                };
            });
            this.error = undefined;
        } else if (error) {
            console.error('Error loading assets:', error);
            this.error = error.body?.message || 'Error loading memberships';
            this.showToast('Error', this.error, 'error');
            this.memberships = [];
        }
    }

    connectedCallback() {
        // Set default dates: start in 7 days, end in 37 days (30-day freeze)
        const today = new Date();
        const start = new Date(today);
        start.setDate(start.getDate() + 7);
        const end = new Date(start);
        end.setDate(end.getDate() + 30);

        this.startDate = start.toISOString().split('T')[0];
        this.endDate = end.toISOString().split('T')[0];
    }

    get hasMemberships() {
        return this.memberships && this.memberships.length > 0;
    }

    get isLoading() {
        return !this.memberships && !this.error;
    }

    get canSubmit() {
        return this.selectedAssetIds.length > 0 &&
               this.startDate &&
               this.endDate &&
               this.reasonCategory;
    }

    get freezeDuration() {
        if (!this.startDate || !this.endDate) return '';
        const start = new Date(this.startDate);
        const end = new Date(this.endDate);
        const days = Math.ceil((end - start) / (1000 * 60 * 60 * 24));
        return `${days} days`;
    }

    handleAssetSelection(event) {
        this.selectedAssetIds = event.detail.value;
    }

    handleStartDateChange(event) {
        this.startDate = event.target.value;
    }

    handleEndDateChange(event) {
        this.endDate = event.target.value;
    }

    handleReasonCategoryChange(event) {
        this.reasonCategory = event.detail.value;
    }

    handleReasonNotesChange(event) {
        this.reasonNotes = event.target.value;
    }

    handleSubmit() {
        console.log('=== SUBMIT CLICKED ===');
        console.log('canSubmit:', this.canSubmit);
        console.log('selectedAssetIds:', this.selectedAssetIds);
        console.log('startDate:', this.startDate);
        console.log('endDate:', this.endDate);
        console.log('reasonCategory:', this.reasonCategory);

        if (!this.canSubmit) {
            this.showToast('Error', 'Please fill in all required fields', 'error');
            return;
        }

        this.isSubmitting = true;

        const requests = this.selectedAssetIds.map(assetId => ({
            assetId: assetId,
            accountId: this.recordId,
            startDate: this.startDate,
            endDate: this.endDate,
            reasonCategory: this.reasonCategory,
            reasonNotes: this.reasonNotes || ''
        }));

        console.log('Requests payload:', JSON.stringify(requests));
        console.log('Calling Apex method...');

        createFreezeRequest({ requests: requests })
            .then(result => {
                console.log('✅ Freeze request success:', result);

                // Success!
                this.showToast(
                    'Success!',
                    `Created ${requests.length} freeze request(s) with amendment Quotes. Quotes have been automatically repriced.`,
                    'success'
                );
                this.isSubmitting = false;

                // Reset form
                this.selectedAssetIds = [];
                this.reasonNotes = '';
            })
            .catch(error => {
                console.error('=== APEX CALL FAILED ===');
                console.error('Full error object:', error);
                console.error('Error type:', typeof error);
                console.error('Error body:', error.body);
                console.error('Error message:', error.message);
                console.error('Error statusText:', error.statusText);
                console.error('Error status:', error.status);

                let errorMessage = 'Unknown error occurred';

                // Try to extract meaningful error
                try {
                    if (error.body && error.body.message) {
                        errorMessage = error.body.message;
                    } else if (error.body && error.body.pageErrors && error.body.pageErrors.length > 0) {
                        errorMessage = error.body.pageErrors[0].message;
                    } else if (error.message) {
                        errorMessage = error.message;
                    } else if (error.statusText) {
                        errorMessage = error.statusText;
                    }
                } catch(e) {
                    console.error('Error extracting error message:', e);
                    errorMessage = 'Error processing response';
                }

                console.error('Final error message:', errorMessage);

                this.error = errorMessage;
                this.isSubmitting = false;

                // Show user-friendly error
                this.showToast('Request Failed', errorMessage, 'error');
            });
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }
}