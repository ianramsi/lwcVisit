# visit-telemetry-score Specification

## Purpose
Produces a deterministic 0–50 telemetry score for each completed visit from location, duration, and physical-proof evidence, forming the non-AI half of the visit quality score.

## Requirements

### Requirement: Telemetry score composition
At check-out the system SHALL compute and store a location score (0–20), a duration score (0–15), a physical-proof score (0–15), and a telemetry score equal to their sum (0–50). The same inputs SHALL always produce the same score. Cancelled visits SHALL NOT be scored.

#### Scenario: Perfect visit
- **WHEN** a visit scores 20 for location, 15 for duration, and 15 for proof
- **THEN** the telemetry score is 50 and each component is stored

#### Scenario: Cancelled visit
- **WHEN** a visit is cancelled
- **THEN** no telemetry score is stored

### Requirement: Location score
With R the geofence radius and D the drive-by distance, the location score SHALL be: 20 if check-in and check-out are both within R of the target; 12 if check-in was outside (up to D) with an exception reason and check-out is within R of the check-in point; 10 if check-in was within R and check-out is between R and D from the target; otherwise 5.

#### Scenario: On-site throughout
- **WHEN** check-in is 90 m and check-out 110 m from the target with R = 300 m
- **THEN** the location score is 20

#### Scenario: Off-site meeting that stayed put
- **WHEN** check-in is 600 m from the target with reason `Met at External Cafe/Restaurant` and check-out is 40 m from the check-in point
- **THEN** the location score is 12

#### Scenario: Wandered off
- **WHEN** check-in is 100 m and check-out 500 m from the target
- **THEN** the location score is 10

#### Scenario: Drive-by
- **WHEN** check-in is 100 m and check-out 1,500 m from the target with D = 1000 m
- **THEN** the location score is 5

#### Scenario: Far check-in
- **WHEN** check-in is 1,200 m from the target
- **THEN** the location score is 5

#### Scenario: Off-site and moved
- **WHEN** check-in is 600 m from the target with a reason and check-out is 700 m from the check-in point
- **THEN** the location score is 5

#### Scenario: Missing check-out location
- **WHEN** the visit is marked as missing check-out location
- **THEN** the location score is 5

### Requirement: Rep-pinned target cap
When the target's location source was `Rep Pinned` at check-in, the location score SHALL NOT exceed 12. A `Manager Verified` location SHALL NOT be capped.

#### Scenario: Pinned target, on-site
- **WHEN** a rep-pinned target would otherwise earn 20 location points
- **THEN** the location score is 12

### Requirement: Duration score
With M the configured minimum duration, the duration score SHALL be: 15 if duration is 15 minutes or more, or if purpose is `Final Confirmation / Contracting` and duration is at least M; 10 if duration is at least M but under 15 minutes; 0 if duration is under M.

#### Scenario: Long visit
- **WHEN** duration is 32 minutes
- **THEN** the duration score is 15

#### Scenario: Medium visit
- **WHEN** duration is 12 minutes for an initial canvassing visit with M = 10
- **THEN** the duration score is 10

#### Scenario: Short final confirmation
- **WHEN** duration is 11 minutes for a final-confirmation visit with M = 10
- **THEN** the duration score is 15

#### Scenario: Short visit
- **WHEN** duration is 7 minutes with M = 10
- **THEN** the duration score is 0

### Requirement: Physical-proof score
The physical-proof score SHALL be the sum of: 6 for a proof photo not flagged duplicate; 5 for a client signature captured within R of the check-in location, or 2 for a declined reason; 4 when the contact (or Lead) has a phone or email and PDP consent is true. A duplicate photo SHALL make the physical-proof score 0.

#### Scenario: Full proof
- **WHEN** the photo is unique, the signature was captured 20 m from check-in, and the contact has an email with consent given
- **THEN** the physical-proof score is 15

#### Scenario: Signature declined, no consent
- **WHEN** the photo is unique, the signature was declined, and consent is false
- **THEN** the physical-proof score is 8

#### Scenario: Signature captured far away
- **WHEN** the signature was captured 900 m from the check-in location with R = 300 m
- **THEN** the signature contributes 0 points

#### Scenario: Duplicate photo
- **WHEN** the visit is flagged as a duplicate photo
- **THEN** the physical-proof score is 0

### Requirement: Score is final once stored
The telemetry score and its components SHALL NOT be changed by reps after check-out.

#### Scenario: Rep edits score
- **WHEN** a rep attempts to change the telemetry score of a completed visit
- **THEN** the edit is rejected
