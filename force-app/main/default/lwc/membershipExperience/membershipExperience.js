import { LightningElement, track } from 'lwc';

export default class MembershipExperience extends LightningElement {
    @track showCheckout = false;
    @track checkoutData = {};

    handleCheckout(event) {
        // Capture checkout data from membershipSelector
        const detail = event.detail;

        // Map the data structure for checkoutFlow
        this.checkoutData = {
            location: this.getLocationLabel(detail.location),
            tierName: detail.tierName,
            monthlyPrice: detail.monthlyPrice,
            initiationFee: detail.initiationFee,
            addOns: detail.addOns,
            promoCode: detail.promoCode,
            totalMonthly: detail.totalMonthly,
            totalDueToday: detail.totalDueToday
        };

        // Show checkout
        this.showCheckout = true;

        // Scroll to top
        window.scrollTo({ top: 0, behavior: 'smooth' });
    }

    handleCancelCheckout() {
        // Return to membership selector
        this.showCheckout = false;
        window.scrollTo({ top: 0, behavior: 'smooth' });
    }

    handleOrderComplete(event) {
        // Order completed successfully
        console.log('Order completed:', event.detail);

        // In a real implementation, you might:
        // 1. Navigate to account page
        // 2. Send analytics event
        // 3. Trigger confirmation email
        // For now, just stay on confirmation screen
    }

    getLocationLabel(locationCode) {
        // This would ideally come from the club locations data
        // For now, return the code as-is
        return locationCode || 'Selected Location';
    }
}
