// Schedule the daily freeze lifecycle job
String jobId = FreezeLifecycleScheduler.scheduleDaily();
System.debug('✅ Scheduled Freeze Lifecycle job: ' + jobId);

// Verify
List<CronTrigger> jobs = [
    SELECT Id, CronJobDetail.Name, NextFireTime, State
    FROM CronTrigger
    WHERE CronJobDetail.Name = 'Freeze Lifecycle Daily'
];

for (CronTrigger job : jobs) {
    System.debug('Job: ' + job.CronJobDetail.Name);
    System.debug('Next run: ' + job.NextFireTime);
    System.debug('State: ' + job.State);
}
