# visit-verification-routing Specification

## Purpose
Combines telemetry and AI scores into a visit verdict, routes suspicious visits to the rep's manager for investigation, and surfaces coaching opportunities, while keeping audit details away from reps.

## Requirements

### Requirement: Total visit score
When AI scoring reaches `Scored`, the system SHALL show a total visit score equal to telemetry score + consistency score + summary score (0–100). Until then the total SHALL be blank, never a partial sum.

#### Scenario: Scored visit
- **WHEN** a visit has telemetry 42, consistency 16, and summary 24
- **THEN** the total visit score is 82

#### Scenario: Awaiting AI
- **WHEN** a visit's AI scoring status is `Sent`
- **THEN** the total visit score is blank

### Requirement: Verification tier
When AI scoring reaches `Scored`, the system SHALL set the tier: `Flagged for Investigation` if any fraud flag is present or the total is below the alert threshold (default 55); otherwise `Verified` if the total is at or above the verified threshold (default 75); otherwise `Coaching Needed`.

#### Scenario: Verified
- **WHEN** a scored visit totals 82 with no fraud flags
- **THEN** the tier is `Verified`

#### Scenario: Coaching needed
- **WHEN** a scored visit totals 63 with no fraud flags
- **THEN** the tier is `Coaching Needed`

#### Scenario: Low score
- **WHEN** a scored visit totals 48
- **THEN** the tier is `Flagged for Investigation`

#### Scenario: High score with fraud flag
- **WHEN** a scored visit totals 88 and has a duplicate photo
- **THEN** the tier is `Flagged for Investigation`

### Requirement: Verification thresholds are settings
The verified threshold (default 75) and the alert threshold (default 55) SHALL be org-level settings admins can change without deployment; blank values SHALL fall back to the defaults.

#### Scenario: Admin raises the bar
- **WHEN** an admin sets the verified threshold to 80
- **THEN** a visit scoring 78 with no flags becomes `Coaching Needed`

### Requirement: Deterministic fraud flags route at check-out
At check-out the system SHALL check for a duplicate photo, and for off-site check-in combined with a short visit. Any match SHALL immediately set tier `Flagged for Investigation` and investigation status `Pending Manager Review`, record the flag reasons, and alert the manager, without waiting for AI.

#### Scenario: Duplicate photo
- **WHEN** a rep checks out a visit whose photo duplicates another visit's
- **THEN** the visit is `Flagged for Investigation` with reason "Duplicate photo" right after check-out
- **AND** the manager is alerted before AI scoring finishes

#### Scenario: Off-site and short
- **WHEN** a visit was checked in outside the geofence and is flagged as a short visit
- **THEN** the visit is flagged at check-out with reason "Off-site check-in with short visit"

#### Scenario: Off-site but long enough
- **WHEN** a visit was checked in outside the geofence and lasted 40 minutes
- **THEN** no fraud flag is set at check-out

### Requirement: Prompt injection is a fraud flag
When the AI result has the prompt-injection flag set, the system SHALL add the reason "Suspected AI manipulation" and set the tier to `Flagged for Investigation`.

#### Scenario: Injection detected
- **WHEN** a scored result arrives with the prompt-injection flag set
- **THEN** the visit is `Flagged for Investigation` with reason "Suspected AI manipulation"

### Requirement: Failed AI scoring leaves the tier unset
When AI scoring is `Failed`, the system SHALL NOT assign a tier based on scores and SHALL leave the total blank. A tier already set by a check-out fraud flag SHALL remain.

#### Scenario: Failed without flags
- **WHEN** AI scoring fails for a visit with no fraud flags
- **THEN** the tier is blank and the visit appears in the "Scoring Failed" list

#### Scenario: Failed with a check-out flag
- **WHEN** AI scoring fails for a visit already flagged for a duplicate photo
- **THEN** the tier stays `Flagged for Investigation`

### Requirement: Investigation status
Investigation status SHALL be `Not Required` for `Verified` and `Coaching Needed`, and `Pending Manager Review` when a visit is first flagged. Managers and admins SHALL be able to set `Excused / Valid` or `Rejected / Fake Visit` on completed visits; reps SHALL NOT change it.

#### Scenario: Manager excuses a visit
- **WHEN** a manager sets a flagged visit's investigation status to `Excused / Valid`
- **THEN** the status is saved even though the visit is completed

#### Scenario: Rep attempts to excuse
- **WHEN** a rep attempts to change the investigation status of their visit
- **THEN** the change is rejected

#### Scenario: Manager edits other fields
- **WHEN** a manager attempts to change the meeting summary of a completed visit
- **THEN** the change is rejected

### Requirement: Manager alert for flagged visits
When a visit first becomes `Flagged for Investigation`, the system SHALL alert the owning rep's manager once: a high-priority Task assigned to the manager, a bell notification, and an email, each identifying the rep and target, linking the visit, and including flag reasons and the AI audit summary when available.

#### Scenario: First flag
- **WHEN** a visit becomes `Flagged for Investigation`
- **THEN** the rep's manager receives one Task, one bell notification, and one email linking the visit

#### Scenario: Flagged twice
- **WHEN** a visit flagged at check-out is later scored by AI with a low total
- **THEN** no second alert is sent

#### Scenario: Rep without manager
- **WHEN** the rep has no manager set
- **THEN** no alert is sent and the visit is still flagged

### Requirement: Manager work queues and coaching report
The system SHALL provide list views for visits that are flagged and pending review, coaching needed, and scoring failed, and a weekly coaching report of the last 7 days' visits grouped by rep, showing tier counts and average total score.

#### Scenario: Pending review queue
- **WHEN** a manager opens the "Flagged – Pending Review" list view
- **THEN** it lists flagged visits of their reps with investigation status `Pending Manager Review`

#### Scenario: Weekly coaching report
- **WHEN** a manager runs the weekly coaching report
- **THEN** each rep appears with counts of `Verified`, `Coaching Needed`, and `Flagged for Investigation` visits and their average total score for the last 7 days

### Requirement: Rep visibility of AI results
Reps SHALL be able to see the consistency, summary, and total scores of their own visits. Reps SHALL NOT see the AI audit summary, verification tier, fraud flag reasons, or investigation status.

#### Scenario: Rep views a scored visit
- **WHEN** a rep opens their scored visit
- **THEN** the AI and total scores are visible
- **AND** the audit summary, tier, flag reasons, and investigation status are not
