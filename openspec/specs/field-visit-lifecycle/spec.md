# field-visit-lifecycle Specification

## Purpose
Governs a field visit from check-in through completion or cancellation, using server time as the authority, so every visit has a trustworthy start, end, duration, and final state.

## Requirements

### Requirement: Visit entry points
Reps SHALL be able to start a visit from the mobile navigation tab, the Home page, an App page, and an Account or Lead record page. When opened from a record page, that record SHALL be preselected as the target.

#### Scenario: Launched from an Account page
- **WHEN** a rep opens the visit experience on an Account record page
- **THEN** that Account is preselected as the target with target type `Account_Contact`

#### Scenario: Launched from the mobile tab
- **WHEN** a rep opens the visit experience from the mobile navigation tab
- **THEN** the rep chooses between an existing Account or a Lead as the target

### Requirement: Check-in creates an in-progress visit
A successful check-in SHALL create a visit with status `In Progress`, owned by the rep, recording the target, target type, check-in coordinates, and a check-in time taken from the server clock.

#### Scenario: Successful check-in
- **WHEN** a rep checks in to a Lead inside the geofence
- **THEN** a visit exists with status `In Progress`, target type `Lead`, the Lead linked, and a server-stamped check-in time

### Requirement: One open visit per rep
A rep SHALL have at most one `In Progress` visit at a time. A check-in attempt while another visit is open SHALL be rejected.

#### Scenario: Second check-in attempt
- **WHEN** a rep with an `In Progress` visit attempts to check in to a different target
- **THEN** the check-in is rejected
- **AND** the rep is directed to the open visit

### Requirement: Resume an open visit
When a rep opens the visit experience while they have an `In Progress` visit, the system SHALL resume that visit in its active state, with entered data restored and the elapsed timer counting from the server check-in time.

#### Scenario: App closed mid-visit
- **WHEN** a rep checked in 7 minutes ago, closed the app, and reopens the visit experience
- **THEN** the open visit is shown with an elapsed time of about 7 minutes
- **AND** previously entered data is restored

### Requirement: Check-out prerequisites
Check-out SHALL require: a visit purpose; a contact when target type is `Account_Contact`; a proof photo; a meeting summary; and either a client signature or a signature-declined reason.

#### Scenario: Missing photo
- **WHEN** a rep attempts to check out without a proof photo
- **THEN** check-out is rejected and the missing photo is named

#### Scenario: All prerequisites met
- **WHEN** purpose, contact, photo, summary, and signature are present
- **THEN** check-out proceeds

### Requirement: Short-visit warning
When a rep checks out before the configured minimum duration, the system SHALL warn that the visit will be flagged as short and its score lowered, and SHALL let the rep stay in the visit or confirm early check-out. Check-out SHALL NOT be blocked for duration.

#### Scenario: Rep stays after warning
- **WHEN** a rep taps check-out 6 minutes after check-in and chooses to stay
- **THEN** the visit remains `In Progress`

#### Scenario: Rep confirms early check-out
- **WHEN** a rep taps check-out 6 minutes after check-in and confirms
- **THEN** the visit is completed and flagged as a short visit

### Requirement: Server-determined completion
On check-out the system SHALL set status `Completed`, stamp the check-out time from the server clock, compute duration in whole minutes from server check-in and check-out times, and set the short-visit flag when duration is below the configured minimum, regardless of what the client displayed.

#### Scenario: Client clock is wrong
- **WHEN** the device clock is 20 minutes ahead and the rep checks out 8 minutes after the server check-in time
- **THEN** the stored duration is 8 minutes and the visit is flagged short

### Requirement: Rep cancellation
A rep SHALL be able to cancel their `In Progress` visit by choosing a reason (`Client Not Available`, `Wrong Target Selected`, `Rescheduled`). A cancelled visit SHALL keep its record, receive no score, and create no activity or pipeline records.

#### Scenario: Client not available
- **WHEN** a rep cancels an open visit with reason `Client Not Available`
- **THEN** the visit status is `Cancelled` with that reason
- **AND** the rep can check in to a new visit

### Requirement: Stale visit auto-cancellation
A scheduled job SHALL run nightly and cancel every visit that has been `In Progress` longer than the configured stale-visit cutoff, with reason `Auto-Cancelled (Stale)`, and SHALL notify the owning rep.

#### Scenario: Forgotten visit
- **WHEN** a visit has been `In Progress` for 14 hours and the cutoff is 12 hours
- **THEN** the nightly job sets it to `Cancelled` with reason `Auto-Cancelled (Stale)`
- **AND** the rep receives a notification

#### Scenario: Recent visit untouched
- **WHEN** a visit has been `In Progress` for 3 hours
- **THEN** the nightly job leaves it unchanged

### Requirement: Completed visits are locked
After a visit is `Completed` or `Cancelled`, reps SHALL NOT be able to change its telemetry, proof, qualification, or status fields. System-computed fields SHALL NOT be editable by reps at any stage.

#### Scenario: Rep edits summary after check-out
- **WHEN** a rep edits the meeting summary of their completed visit
- **THEN** the edit is rejected

#### Scenario: Rep edits geofence flag during visit
- **WHEN** a rep attempts to clear the outside-geofence flag on their in-progress visit
- **THEN** the edit is rejected

### Requirement: Visit visibility
A visit SHALL be visible to its owning rep, to users above the rep in the role hierarchy, and to admins, and SHALL NOT be visible to peer reps.

#### Scenario: Peer rep
- **WHEN** a rep searches for a visit owned by another rep at the same level
- **THEN** the visit is not visible

#### Scenario: Manager
- **WHEN** the rep's manager opens the rep's visit
- **THEN** the visit is visible
