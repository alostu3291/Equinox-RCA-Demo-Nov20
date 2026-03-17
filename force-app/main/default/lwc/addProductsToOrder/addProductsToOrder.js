import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import addProductsToOrder from '@salesforce/apex/PlaceSalesTransactionFlowAction.addProductsToOrder';
import getAvailableProducts from '@salesforce/apex/PlaceSalesTransactionFlowAction.getAvailableProducts';

const ORDER_FIELDS = ['Order.Pricebook2Id'];

export default class AddProductsToOrder extends LightningElement {
    @api recordId; // Order ID
    @track availableProducts = [];
    @track selectedProductIds = new Set();
    @track isLoading = false;
    @track isLoadingProducts = false;
    orderData;
    wiredProductsResult;

    // Get Order to get Pricebook2Id
    @wire(getRecord, { recordId: '$recordId', fields: ORDER_FIELDS })
    orderRecord;

    // Get available products when Order loads
    @wire(getAvailableProducts, { orderId: '$recordId' })
    wiredProducts(result) {
        this.wiredProductsResult = result;
        this.isLoadingProducts = true;
        if (result.data) {
            this.availableProducts = result.data.map(product => ({
                ...product,
                label: `${product.productName} - $${product.unitPrice}`
            }));
            this.isLoadingProducts = false;
        } else if (result.error) {
            this.showToast('Error', 'Failed to load products', 'error');
            this.isLoadingProducts = false;
        }
    }

    handleProductSelection(event) {
        const productId = event.target.dataset.id;
        if (event.target.checked) {
            this.selectedProductIds.add(productId);
        } else {
            this.selectedProductIds.delete(productId);
        }
        // Force reactivity
        this.selectedProductIds = new Set(this.selectedProductIds);
    }

    handleAddProducts() {
        if (this.selectedProductIds.size === 0) {
            this.showToast('Warning', 'Please select at least one product', 'warning');
            return;
        }

        this.isLoading = true;
        const selectedIds = Array.from(this.selectedProductIds);

        addProductsToOrder({
            orderId: this.recordId,
            pricebookEntryIds: selectedIds
        })
            .then(result => {
                if (result.success) {
                    this.showToast(
                        'Success',
                        `${selectedIds.length} product(s) added to Order with quantity = 1`,
                        'success'
                    );
                    // Clear selections
                    this.selectedProductIds.clear();
                    this.uncheckAllBoxes();
                    // Refresh the page
                    return refreshApex(this.wiredProductsResult);
                } else {
                    this.showToast('Error', result.errorMessage, 'error');
                }
            })
            .catch(error => {
                this.showToast('Error', error.body?.message || 'An error occurred', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    uncheckAllBoxes() {
        const checkboxes = this.template.querySelectorAll('lightning-input[type="checkbox"]');
        checkboxes.forEach(checkbox => {
            checkbox.checked = false;
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    get hasProducts() {
        return this.availableProducts && this.availableProducts.length > 0;
    }

    get hasSelectedProducts() {
        return this.selectedProductIds.size > 0;
    }

    get buttonLabel() {
        return this.hasSelectedProducts
            ? `Add ${this.selectedProductIds.size} Product(s) (Qty = 1)`
            : 'Add Products';
    }

    get noProductsMessage() {
        return 'No products available in the Order\'s pricebook with ProductSellingModel.';
    }
}
