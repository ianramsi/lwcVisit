# field-sales-config Specification

## Purpose
Gives Salesforce admins one org-level place to tune field-visit governance rules (geofence, duration, stale visits, alert threshold) without code changes or deployments.

## Requirements

### Requirement: Org-level governance settings
The system SHALL provide one org-level set of field-visit governance settings with these values and defaults: maximum geofence radius 300 m, allow check-in outside geofence `true`, minimum visit duration 10 minutes, drive-by distance 1000 m, stale-visit cutoff 12 hours, and AI alert score threshold 55.

#### Scenario: Defaults after installation
- **WHEN** the change is deployed to an org with no prior configuration
- **THEN** the governance settings exist with radius 300 m, allow-outside `true`, minimum duration 10 min, drive-by 1000 m, stale cutoff 12 h, and AI threshold 55

### Requirement: Settings apply without deployment
The system SHALL read governance settings at the time each rule is evaluated, so an admin change takes effect on the next check-in, check-out, or scheduled run without a code change or redeployment.

#### Scenario: Admin narrows the geofence
- **WHEN** an admin changes the maximum geofence radius from 300 m to 200 m
- **AND** a rep then checks in 250 m from the target
- **THEN** the check-in is evaluated as outside the geofence

#### Scenario: Admin disables off-site check-in
- **WHEN** an admin sets allow check-in outside geofence to `false`
- **THEN** the next off-site check-in attempt is blocked

### Requirement: Safe fallback when settings are missing
If the governance settings record is missing or a value is blank, the system SHALL use the documented default for that value and SHALL NOT block reps from checking in or out.

#### Scenario: Blank minimum duration
- **WHEN** the minimum visit duration value is blank
- **THEN** the system evaluates short visits against 10 minutes

### Requirement: Only admins change settings
Only users with Salesforce admin rights SHALL be able to change governance settings; reps and managers SHALL be able to read them only through the behavior they drive.

#### Scenario: Rep cannot edit settings
- **WHEN** a sales rep attempts to modify the governance settings
- **THEN** the change is not permitted
