import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getClubLocations from '@salesforce/apex/MembershipSelectorController.getClubLocations';

export default class MembershipSelector extends LightningElement {
    @track selectedLocation = '';
    @track selectedTierId = '';
    @track selectedAddOns = [];
    @track promoCode = '';
    @track isLoading = false;
    @track clubLocations = [];

    // Membership Tiers (matching Equinox tiers)
    membershipTiers = [
        {
            id: 'select',
            name: 'Select',
            monthlyPrice: 215,
            initiationFee: 100,
            isPopular: false,
            features: [
                'Access to your home club',
                'Group fitness classes',
                'Locker room amenities',
                'Mobile app access'
            ]
        },
        {
            id: 'all-access',
            name: 'All Access',
            monthlyPrice: 290,
            initiationFee: 150,
            isPopular: true,
            features: [
                'Access to all Equinox locations',
                'Premium group fitness classes',
                'Spa services (discounted)',
                'Priority class booking',
                'Guest privileges (2 per month)'
            ]
        },
        {
            id: 'destination',
            name: 'Destination',
            monthlyPrice: 345,
            initiationFee: 200,
            isPopular: false,
            features: [
                'All Access benefits',
                'Access to Destination clubs',
                'Enhanced spa services',
                'Unlimited guest privileges',
                'Premium workshops'
            ]
        },
        {
            id: 'destination-hy',
            name: 'Destination + HY',
            monthlyPrice: 425,
            initiationFee: 0,
            isPopular: false,
            features: [
                'All Destination benefits',
                'Hudson Yards access',
                'VIP concierge services',
                'Private training space',
                'Exclusive member events',
                'No initiation fee'
            ]
        }
    ];

    // Add-on options
    addOnOptions = [
        { id: 'family', label: 'Family Add-on', price: 50 },
        { id: 'pt-6', label: 'Personal Training (6 sessions)', price: 600 },
        { id: 'pt-12', label: 'Personal Training (12 sessions)', price: 1100 },
        { id: 'digital', label: 'Equinox+ Digital', price: 40 }
    ];

    connectedCallback() {
        this.loadClubLocations();
    }

    // ==================== DATA LOADING ====================

    loadClubLocations() {
        this.isLoading = true;
        getClubLocations()
            .then(result => {
                this.clubLocations = result.map(location => ({
                    label: `${location.City__c}, ${location.State__c}`,
                    value: location.Location_Code__c
                }));
                this.isLoading = false;
            })
            .catch(error => {
                this.showError('Error loading locations', error);
                this.isLoading = false;
            });
    }

    // ==================== EVENT HANDLERS ====================

    handleLocationChange(event) {
        this.selectedLocation = event.detail.value;
    }

    handleTierSelect(event) {
        this.selectedTierId = event.currentTarget.dataset.tierId;
    }

    handleAddOnToggle(event) {
        const addonId = event.currentTarget.dataset.addonId;
        const isChecked = event.detail.checked;

        if (isChecked) {
            if (!this.selectedAddOns.includes(addonId)) {
                this.selectedAddOns = [...this.selectedAddOns, addonId];
            }
        } else {
            this.selectedAddOns = this.selectedAddOns.filter(id => id !== addonId);
        }
    }

    handlePromoCodeChange(event) {
        this.promoCode = event.detail.value;
    }

    applyPromoCode() {
        if (this.promoCode.toUpperCase() === 'FITLIFE') {
            this.showSuccess('Promo code applied', 'FITLIFE promotion applied - 10% off!');
        } else if (this.promoCode) {
            this.showError('Invalid promo code', 'Please check your code and try again');
        }
    }

    showAnnualPricing(event) {
        event.preventDefault();
        this.showInfo('Annual Pricing', 'Annual billing available at checkout with 17% discount');
    }

    handleCheckout() {
        if (!this.selectedLocation) {
            this.showError('Select Location', 'Please select your home club');
            return;
        }
        if (!this.selectedTierId) {
            this.showError('Select Membership', 'Please choose a membership tier');
            return;
        }

        // Dispatch event for checkout flow
        const event = new CustomEvent('checkout', {
            detail: {
                location: this.selectedLocation,
                tier: this.selectedTierId,
                tierName: this.selectedTierName,
                monthlyPrice: this.selectedTierPrice,
                initiationFee: this.selectedInitiationFee,
                addOns: this.selectedAddOnsList,
                promoCode: this.promoCode,
                totalMonthly: this.totalMonthly,
                totalDueToday: this.totalInitiation
            }
        });
        this.dispatchEvent(event);
    }

    // ==================== COMPUTED PROPERTIES ====================

    get membershipTiers() {
        return this.membershipTiers.map(tier => ({
            ...tier,
            cardClass: this.getTierCardClass(tier.id)
        }));
    }

    getTierCardClass(tierId) {
        let classes = ['tier-card'];
        if (tierId === this.selectedTierId) {
            classes.push('selected');
        }
        const tier = this.membershipTiers.find(t => t.id === tierId);
        if (tier && tier.isPopular) {
            classes.push('popular');
        }
        return classes.join(' ');
    }

    get selectedTier() {
        return this.membershipTiers.find(t => t.id === this.selectedTierId);
    }

    get selectedTierName() {
        return this.selectedTier ? this.selectedTier.name : '';
    }

    get selectedTierPrice() {
        return this.selectedTier ? this.selectedTier.monthlyPrice : 0;
    }

    get selectedInitiationFee() {
        return this.selectedTier ? this.selectedTier.initiationFee : 0;
    }

    get selectedAddOnsList() {
        return this.addOnOptions.filter(addon =>
            this.selectedAddOns.includes(addon.id)
        ).map(addon => ({
            id: addon.id,
            name: addon.label,
            price: addon.price
        }));
    }

    get hasAddOns() {
        return this.selectedAddOns.length > 0;
    }

    get totalMonthly() {
        let total = this.selectedTierPrice;

        // Add monthly add-ons
        this.selectedAddOnsList.forEach(addon => {
            if (addon.id === 'family' || addon.id === 'digital') {
                total += addon.price;
            }
        });

        // Apply promo code discount
        if (this.promoCode.toUpperCase() === 'FITLIFE') {
            total = total * 0.9; // 10% off
        }

        return Math.round(total);
    }

    get totalInitiation() {
        let total = this.selectedInitiationFee;

        // Add one-time fees from PT packages
        this.selectedAddOnsList.forEach(addon => {
            if (addon.id === 'pt-6' || addon.id === 'pt-12') {
                total += addon.price;
            }
        });

        return total;
    }

    get checkoutDisabled() {
        return !this.selectedLocation || !this.selectedTierId;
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

    showError(title, error) {
        let message = 'An error occurred';
        if (error && error.body && error.body.message) {
            message = error.body.message;
        } else if (typeof error === 'string') {
            message = error;
        }

        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: 'error'
            })
        );
    }
}
