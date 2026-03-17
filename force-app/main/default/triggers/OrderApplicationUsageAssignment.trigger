/**
 * Trigger to create ApplicationUsageAssignment for RCA orders
 * This is required for the RLM flow to successfully assetize orders
 */
trigger OrderApplicationUsageAssignment on Order (after insert, after update) {
    List<Id> orderIdsNeedingAssignment = new List<Id>();

    for (Order o : Trigger.new) {
        // Check if order was just activated
        Boolean justActivated = (Trigger.isInsert && o.Status == 'Activated') ||
                               (Trigger.isUpdate && o.Status == 'Activated' &&
                                Trigger.oldMap.get(o.Id).Status != 'Activated');

        if (justActivated) {
            orderIdsNeedingAssignment.add(o.Id);
        }
    }

    if (!orderIdsNeedingAssignment.isEmpty()) {
        // Call future method to create assignments (avoids mixed DML)
        OrderApplicationUsageHelper.createApplicationUsageAssignments(orderIdsNeedingAssignment);
    }
}
