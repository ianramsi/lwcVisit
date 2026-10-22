/**
 * Post-Deployment Script for Field Visit Core (Task 8.3)
 *
 * 1. Schedules StaleVisitCancelJob daily at 01:00 Asia/Jakarta (0 0 1 * * ?).
 * 2. Assigns Field_Visit_Rep to sales rep test user (Standard User).
 * 3. Assigns Field_Visit_Manager and Field_Visit_Admin to manager/admin user (Team Lead Demo).
 * 4. Verifies User.ManagerId relationship between test rep and manager.
 *
 * Added by visit-ai-scoring (task 9.1):
 * 5. Schedules VisitAIScoringSweepJob at minutes 0, 15, 30 and 45 of every hour (skips jobs that already exist).
 * 6. Assigns Field_Visit_AI_Integration to the admin user, who authorized the n8n credential SF_TamanSafari.
 *    In production assign it to a dedicated integration user instead.
 * 7. Adds every user holding Field_Visit_Manager to the public group Field_Visit_Managers, which the
 *    Field Visit Reports folder is shared with.
 */

// --- 1. Schedule StaleVisitCancelJob ---
String jobName = 'StaleVisitCancelJob - Daily 01:00';
List<CronTrigger> existingJobs = [
    SELECT Id, CronJobDetail.Name, CronExpression, State, NextFireTime
    FROM CronTrigger
    WHERE CronJobDetail.Name = :jobName
];

if (existingJobs.isEmpty()) {
    String cronExp = '0 0 1 * * ?'; // 01:00 AM daily
    Id jobId = System.schedule(jobName, cronExp, new StaleVisitCancelJob());
    System.debug('Successfully scheduled job: ' + jobName + ' (Id: ' + jobId + ')');
} else {
    System.debug('Job already scheduled: ' + jobName + ' (Id: ' + existingJobs[0].Id + ', Next: ' + existingJobs[0].NextFireTime + ')');
}

// --- 2. Resolve Permission Sets ---
Map<String, Id> permSetIds = new Map<String, Id>();
for (PermissionSet ps : [
    SELECT Id, Name
    FROM PermissionSet
    WHERE Name IN ('Field_Visit_Rep', 'Field_Visit_Manager', 'Field_Visit_Admin', 'Field_Visit_AI_Integration')
]) {
    permSetIds.put(ps.Name, ps.Id);
}

// --- 3. Resolve Users ---
User adminUser = [
    SELECT Id, Name, Username
    FROM User
    WHERE Profile.Name = 'System Administrator' AND IsActive = true
    LIMIT 1
];

User repUser = [
    SELECT Id, Name, Username, ManagerId
    FROM User
    WHERE Profile.Name = 'Standard User' AND IsActive = true
    LIMIT 1
];

// Ensure ManagerId relationship
if (repUser.ManagerId != adminUser.Id) {
    repUser.ManagerId = adminUser.Id;
    update repUser;
    System.debug('Updated repUser.ManagerId -> ' + adminUser.Name);
} else {
    System.debug('Verified repUser.ManagerId is already -> ' + adminUser.Name);
}

// --- 4. Assign Permission Sets ---
Set<String> existingAssignmentKeys = new Set<String>();
for (PermissionSetAssignment psa : [
    SELECT AssigneeId, PermissionSetId
    FROM PermissionSetAssignment
    WHERE PermissionSetId IN :permSetIds.values()
]) {
    existingAssignmentKeys.add(psa.AssigneeId + ':' + psa.PermissionSetId);
}

List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();

// Rep gets Field_Visit_Rep
Id repPsId = permSetIds.get('Field_Visit_Rep');
if (repPsId != null && !existingAssignmentKeys.contains(repUser.Id + ':' + repPsId)) {
    newAssignments.add(new PermissionSetAssignment(AssigneeId = repUser.Id, PermissionSetId = repPsId));
}

// Admin / Manager gets Field_Visit_Admin and Field_Visit_Manager
Id adminPsId = permSetIds.get('Field_Visit_Admin');
if (adminPsId != null && !existingAssignmentKeys.contains(adminUser.Id + ':' + adminPsId)) {
    newAssignments.add(new PermissionSetAssignment(AssigneeId = adminUser.Id, PermissionSetId = adminPsId));
}

Id managerPsId = permSetIds.get('Field_Visit_Manager');
if (managerPsId != null && !existingAssignmentKeys.contains(adminUser.Id + ':' + managerPsId)) {
    newAssignments.add(new PermissionSetAssignment(AssigneeId = adminUser.Id, PermissionSetId = managerPsId));
}

// n8n writes AI scores as the user who authorized SF_TamanSafari; that user needs the endpoint class access.
Id integrationPsId = permSetIds.get('Field_Visit_AI_Integration');
if (integrationPsId != null && !existingAssignmentKeys.contains(adminUser.Id + ':' + integrationPsId)) {
    newAssignments.add(new PermissionSetAssignment(AssigneeId = adminUser.Id, PermissionSetId = integrationPsId));
}

if (!newAssignments.isEmpty()) {
    insert newAssignments;
    System.debug('Inserted ' + newAssignments.size() + ' permission set assignments.');
} else {
    System.debug('All permission set assignments already exist.');
}

// --- 5. Schedule VisitAIScoringSweepJob four times an hour ---
Map<String, String> sweepCrons = new Map<String, String>{
    'VisitAIScoringSweepJob - :00' => '0 0 * * * ?',
    'VisitAIScoringSweepJob - :15' => '0 15 * * * ?',
    'VisitAIScoringSweepJob - :30' => '0 30 * * * ?',
    'VisitAIScoringSweepJob - :45' => '0 45 * * * ?'
};
Set<String> scheduledSweeps = new Set<String>();
for (CronTrigger ct : [SELECT CronJobDetail.Name FROM CronTrigger WHERE CronJobDetail.Name IN :sweepCrons.keySet()]) {
    scheduledSweeps.add(ct.CronJobDetail.Name);
}
for (String sweepName : sweepCrons.keySet()) {
    if (scheduledSweeps.contains(sweepName)) {
        System.debug('Job already scheduled: ' + sweepName);
    } else {
        System.schedule(sweepName, sweepCrons.get(sweepName), new VisitAIScoringSweepJob());
        System.debug('Scheduled job: ' + sweepName);
    }
}

// --- 7. Field_Visit_Managers group membership (report folder sharing) ---
List<Group> managerGroups = [SELECT Id FROM Group WHERE DeveloperName = 'Field_Visit_Managers' AND Type = 'Regular' LIMIT 1];
if (!managerGroups.isEmpty() && managerPsId != null) {
    Set<Id> existingMembers = new Set<Id>();
    for (GroupMember gm : [SELECT UserOrGroupId FROM GroupMember WHERE GroupId = :managerGroups[0].Id]) {
        existingMembers.add(gm.UserOrGroupId);
    }
    List<GroupMember> newMembers = new List<GroupMember>();
    for (PermissionSetAssignment psa : [SELECT AssigneeId FROM PermissionSetAssignment WHERE PermissionSetId = :managerPsId]) {
        if (!existingMembers.contains(psa.AssigneeId)) {
            newMembers.add(new GroupMember(GroupId = managerGroups[0].Id, UserOrGroupId = psa.AssigneeId));
            existingMembers.add(psa.AssigneeId);
        }
    }
    if (!newMembers.isEmpty()) {
        insert newMembers;
        System.debug('Added ' + newMembers.size() + ' users to Field_Visit_Managers.');
    }
}

System.debug('Post-deploy execution finished successfully.');
