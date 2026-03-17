/**
 * Scheduled job to manage freeze lifecycle
 *
 * Runs daily at midnight to:
 * 1. Activate freezes that start today
 * 2. End freezes that end today
 *
 * Schedule with: System.schedule('Freeze Lifecycle', '0 0 0 * * ?', new FreezeLifecycleScheduler());
 */
public class FreezeLifecycleScheduler implements Schedulable {

    public void execute(SchedulableContext ctx) {
        System.debug('FreezeLifecycleScheduler: Starting daily freeze lifecycle management');

        try {
            // Activate freezes that start today
            FreezeAssetLifecycleService.activatePendingFreezes();
            System.debug('FreezeLifecycleScheduler: Completed activating pending freezes');

            // End freezes that end today
            FreezeAssetLifecycleService.endActiveFreezes();
            System.debug('FreezeLifecycleScheduler: Completed ending active freezes');

        } catch (Exception e) {
            System.debug('FreezeLifecycleScheduler: Error - ' + e.getMessage());
            // In production, you might want to send an email alert here
        }

        System.debug('FreezeLifecycleScheduler: Completed daily freeze lifecycle management');
    }

    /**
     * Helper method to schedule the job programmatically
     * Run once to set up the daily schedule
     */
    public static String scheduleDaily() {
        // Remove any existing jobs first
        List<CronTrigger> existingJobs = [
            SELECT Id
            FROM CronTrigger
            WHERE CronJobDetail.Name = 'Freeze Lifecycle Daily'
        ];

        for (CronTrigger job : existingJobs) {
            System.abortJob(job.Id);
        }

        // Schedule to run daily at midnight
        String cronExp = '0 0 0 * * ?';
        String jobId = System.schedule('Freeze Lifecycle Daily', cronExp, new FreezeLifecycleScheduler());

        System.debug('Scheduled Freeze Lifecycle job with ID: ' + jobId);
        return jobId;
    }
}
