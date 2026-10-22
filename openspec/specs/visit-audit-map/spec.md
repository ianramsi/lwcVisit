# visit-audit-map Specification

## Purpose
Provides a spatial audit view of a completed visit on a map — pins for each location event, alert badges for anomalies, and a manager-only verification summary — so managers can visually assess visit integrity from the Visit_Form__c record page.

## Requirements

### Requirement: Map pins for visit locations
The system SHALL display up to five map pins on the audit map: the resolved target location, the check-in location, the check-out location, the photo capture location, and the signature capture location. Each pin SHALL use a distinct visual marker. A pin SHALL be omitted when its location data is absent.

#### Scenario: All five locations present
- **WHEN** a completed visit has target coordinates, check-in, check-out, photo, and signature locations
- **THEN** the map SHALL display five distinct pins, each with a unique marker style

#### Scenario: Check-out location missing
- **WHEN** a visit has `Is_Check_Out_Location_Missing__c` set to true
- **THEN** the map SHALL omit the check-out pin and display only the remaining pins

#### Scenario: Photo location absent
- **WHEN** a visit has no `Photo_Location__c` recorded
- **THEN** the map SHALL omit the photo pin and display only the remaining pins

#### Scenario: Signature not captured
- **WHEN** a visit has no `Signature_Location__c` (signature was declined or not yet captured)
- **THEN** the map SHALL omit the signature pin and display only the remaining pins

### Requirement: Pin descriptions show contextual detail
Each map pin's description SHALL include relevant metadata: the target pin SHALL show the target name and address; the check-in pin SHALL show timestamp, distance to target, and GPS accuracy; the check-out pin SHALL show timestamp, duration, and distance to check-in; the photo pin SHALL show capture time; the signature pin SHALL show signer name and capture time.

#### Scenario: Check-in pin description
- **WHEN** a user views the check-in pin on the audit map
- **THEN** the pin description SHALL display the check-in time, the distance to target in metres, and the GPS accuracy in metres

#### Scenario: Check-out pin description
- **WHEN** a user views the check-out pin on the audit map
- **THEN** the pin description SHALL display the check-out time, the visit duration in minutes, and the distance from check-in in metres

#### Scenario: Signature pin description
- **WHEN** a user views the signature pin on the audit map
- **THEN** the pin description SHALL display the signer name and the signature capture time

### Requirement: Target coordinates resolved from existing logic
The audit map SHALL resolve the target's coordinates using the same multi-source resolution as the geofence service: for Accounts, billing geocode, shipping geocode, and visit pin; for Leads, address geocode and visit pin. The minimum-distance coordinate SHALL be used for the target pin.

#### Scenario: Account with multiple coordinate sources
- **WHEN** a visit's Account has billing, shipping, and visit pin coordinates
- **THEN** the target pin SHALL use the coordinate that is closest to the check-in location

#### Scenario: Lead with visit pin only
- **WHEN** a visit's Lead has only a visit pin coordinate
- **THEN** the target pin SHALL use the visit pin coordinate

### Requirement: Alert badges for anomalies
The audit map SHALL display alert badges above the map when any anomaly flag is true: duplicate photo, outside geofence, short visit, check-out location missing, and AI injection suspected. Each badge SHALL identify the specific anomaly with an icon and label text.

#### Scenario: Multiple anomaly flags
- **WHEN** a visit has `Is_Outside_Geofence__c` and `Is_Short_Visit__c` both true
- **THEN** the map SHALL display both the off-site and short-visit alert badges

#### Scenario: No anomalies
- **WHEN** a visit has no anomaly flags set
- **THEN** the map SHALL display no alert badges

### Requirement: Manager-only verification panel
The audit map SHALL display a verification panel showing the verification tier, fraud flag reasons, AI audit summary, and investigation status. This panel SHALL be visible only to users who have field-level security access to `Visit_Verification_Tier__c`. Reps, who lack FLS on these fields, SHALL NOT see the panel.

#### Scenario: Manager views flagged visit
- **WHEN** a manager views a visit with tier `Flagged for Investigation` and fraud flag reasons present
- **THEN** the verification panel SHALL display the tier, each fraud flag reason, the AI audit summary, and the investigation status

#### Scenario: Rep views the same visit
- **WHEN** a rep views the same flagged visit
- **THEN** the verification panel SHALL NOT be rendered; the rep SHALL see only the map pins

#### Scenario: Manager views verified visit
- **WHEN** a manager views a visit with tier `Verified`
- **THEN** the verification panel SHALL display the tier and the AI audit summary, with no fraud flags

### Requirement: Anomaly badges respect field-level security
Alert badges derived from manager-only fields (`AI_Injection_Suspected__c`) SHALL be visible only to users with FLS access to those fields. Badges derived from fields visible to all users (`Is_Outside_Geofence__c`, `Is_Short_Visit__c`, `Is_Duplicate_Photo__c`, `Is_Check_Out_Location_Missing__c`) SHALL be visible to all users who can see the visit.

#### Scenario: Rep sees telemetry-based badges only
- **WHEN** a rep views a visit that is outside geofence, has a short visit, and has AI injection suspected
- **THEN** the rep SHALL see the off-site and short-visit badges but SHALL NOT see the AI injection badge

#### Scenario: Manager sees all badges
- **WHEN** a manager views the same visit
- **THEN** the manager SHALL see the off-site, short-visit, and AI injection badges

### Requirement: Audit map is read-only
The audit map component SHALL NOT modify any visit, account, lead, or file data. It SHALL be a display-only component. Investigation actions SHALL remain on the standard page layout.

#### Scenario: Completed visit displayed
- **WHEN** a user views a completed visit's audit map
- **THEN** the component SHALL display location data without offering any edit or action controls

#### Scenario: In-progress visit
- **WHEN** a user views an in-progress visit
- **THEN** the audit map SHALL still render available pins without modification controls

### Requirement: Lightning Record Page for Visit_Form__c
The system SHALL provide a Lightning Record Page (FlexiPage) for `Visit_Form__c` as the org-default assignment. The page SHALL include the audit map component and retain the existing page-layout sections and the `Retry_AI_Scoring` quick action.

#### Scenario: Record page replaces default layout
- **WHEN** a user navigates to a Visit_Form__c record
- **THEN** the system SHALL render the Lightning Record Page with the audit map component and the standard detail sections

#### Scenario: Retry AI Scoring action available
- **WHEN** a user views the Visit_Form__c record page
- **THEN** the `Retry_AI_Scoring` quick action SHALL be accessible from the page

### Requirement: Map data loaded in a single server call
The audit map SHALL load all required data — visit telemetry, target coordinates, anomaly flags, and verification fields — in a single server round-trip to minimise page load time.

#### Scenario: Audit map loads
- **WHEN** the audit map component initialises on a Visit_Form__c record page
- **THEN** the component SHALL make one server call that returns all pin locations, badge flags, and verification panel data

### Requirement: UI copy in Bahasa Indonesia
All user-visible text in the audit map — pin labels, badge labels, panel headings, and empty-state messages — SHALL be sourced from Custom Labels authored in Bahasa Indonesia.

#### Scenario: Badge label language
- **WHEN** the off-site badge is displayed
- **THEN** the badge label SHALL use the Custom Label value authored in Bahasa Indonesia
