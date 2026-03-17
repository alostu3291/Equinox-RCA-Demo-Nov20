/**
 * Trigger to automatically link Assets to OrderItems
 * This enables the freeze management system to find the correct OrderItem for amendments
 */
trigger AssetTrigger on Asset (after insert, after update) {
    if (Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)) {
        AssetTriggerHandler.linkToOrderItems(Trigger.new);
    }
}
