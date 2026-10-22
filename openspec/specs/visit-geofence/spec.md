# visit-geofence Specification

## Purpose
Determines where a visit target is located and whether a rep is on-site, using server-computed distances so check-in and check-out location evidence cannot be forged by the client.

## Requirements

### Requirement: Target coordinate resolution
The system SHALL resolve a target's coordinates from every available source: for an Account, its billing and shipping geocodes and any rep pin; for a Lead, its address geocode and any rep pin. Distance to the target SHALL be the minimum distance to any resolved coordinate.

#### Scenario: Account with billing and shipping coordinates
- **WHEN** an Account has billing coordinates 900 m away and shipping coordinates 120 m away from the rep
- **THEN** the distance to the target is 120 m

#### Scenario: Lead with geocoded address
- **WHEN** a Lead has address latitude and longitude populated
- **THEN** those coordinates are used as the target location

### Requirement: Check-in blocked without target coordinates
When a target has no resolvable coordinates, the system SHALL block check-in and offer the rep two options: update the target's address, or pin the target at the rep's current location.

#### Scenario: Address not yet geocoded
- **WHEN** a rep selects an Account whose address has no latitude or longitude and no pin
- **THEN** check-in is unavailable
- **AND** the rep is offered "update address" and "pin current location"

### Requirement: Rep pinning restricted to unlocated targets
A rep SHALL be able to pin a target only when the target has no resolvable coordinates. The pin SHALL be stored on the target with location source `Rep Pinned`. Only managers and admins SHALL be able to move an existing pin.

#### Scenario: Rep pins an unlocated Lead
- **WHEN** a rep pins a Lead that has no coordinates
- **THEN** the Lead stores the rep's current coordinates as its pin
- **AND** the Lead's location source is `Rep Pinned`

#### Scenario: Rep cannot move an existing pin
- **WHEN** a rep attempts to pin a target that already has coordinates or a pin
- **THEN** the request is rejected

#### Scenario: Manager moves a pin
- **WHEN** a manager moves the pin of a target
- **THEN** the pin coordinates update

### Requirement: Manager verification of rep pins
A manager or admin SHALL be able to mark a rep-pinned target location as verified, changing its location source to `Manager Verified`.

#### Scenario: Manager verifies a pin
- **WHEN** a manager verifies a target whose location source is `Rep Pinned`
- **THEN** the location source becomes `Manager Verified`

### Requirement: Server-computed distance
The system SHALL compute check-in and check-out distances on the server, using the great-circle (Haversine) formula, from the rep's raw coordinates and the resolved target coordinates. Distance or on-site values sent by the client SHALL be ignored.

#### Scenario: Client reports a false distance
- **WHEN** the client submits check-in coordinates 800 m from the target together with a claimed distance of 50 m
- **THEN** the stored check-in distance is 800 m

### Requirement: Geofence evaluation at check-in
At check-in the system SHALL compare the server-computed distance with the configured radius. Inside: check-in proceeds. Outside with off-site check-in disallowed: check-in is rejected with the distance. Outside with it allowed: the rep must pick an exception reason (`Weak GPS / Indoor Tower`, `Met at External Cafe/Restaurant`, `Different Branch/Building`).

#### Scenario: Inside the geofence
- **WHEN** a rep checks in 120 m from the target with a 300 m radius
- **THEN** the visit is created and marked inside the geofence

#### Scenario: Outside with hard block
- **WHEN** a rep checks in 450 m from the target and off-site check-in is disallowed
- **THEN** no visit is created
- **AND** the rep sees that they are 450 m away and the limit is 300 m

#### Scenario: Outside with soft warning
- **WHEN** a rep checks in 450 m from the target and off-site check-in is allowed
- **THEN** the rep sees the 450 m distance and a warning that off-site check-in lowers the visit score
- **AND** check-in proceeds only after an exception reason is selected
- **AND** the visit is marked outside the geofence with that reason

#### Scenario: Outside without reason via direct API call
- **WHEN** a check-in request outside the geofence reaches the server without an exception reason
- **THEN** the server rejects it

### Requirement: Location evidence at check-out
At check-out the system SHALL store the rep's coordinates, GPS accuracy, distance to target, and distance to the check-in location. If no location fix can be obtained, the rep SHALL still be able to check out, and the visit SHALL be marked as missing check-out location.

#### Scenario: Normal check-out location
- **WHEN** a rep checks out 80 m from the target and 30 m from where they checked in
- **THEN** the visit stores check-out distance 80 m and distance from check-in 30 m

#### Scenario: GPS unavailable at check-out
- **WHEN** the device cannot provide a location at check-out
- **THEN** check-out completes
- **AND** the visit is marked as missing check-out location

### Requirement: GPS accuracy recorded
The system SHALL store the device-reported GPS accuracy in metres with the check-in and check-out coordinates.

#### Scenario: Accuracy captured
- **WHEN** the device reports a position with 35 m accuracy at check-in
- **THEN** the visit stores a check-in accuracy of 35 m
