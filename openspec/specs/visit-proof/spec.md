# visit-proof Specification

## Purpose
Collects physical evidence that a visit happened — a live photo and the client's signature — and records when, where, and in what form each was captured so reuse and fabrication are detectable.

## Requirements

### Requirement: Live photo capture only
The proof photo SHALL be captured from the device camera inside the visit experience. The system SHALL NOT offer selecting an existing image from the gallery or file system.

#### Scenario: Capture from camera
- **WHEN** a rep takes the proof photo
- **THEN** the camera preview opens and the photo is taken from the live feed

#### Scenario: No camera available
- **WHEN** the device has no camera or camera permission is denied
- **THEN** the rep sees an error explaining that a live photo is required
- **AND** no file-picker alternative is offered

### Requirement: One proof photo per visit
Each visit SHALL hold exactly one proof photo. Taking a new photo while the visit is `In Progress` SHALL replace the previous one. Photos SHALL NOT be added or replaced after the visit is completed or cancelled.

#### Scenario: Retake
- **WHEN** a rep takes a second photo during an open visit
- **THEN** the visit's proof photo is the second photo and the first is no longer attached as proof

### Requirement: Photo watermark
The stored photo SHALL carry a burned-in band showing the target name, the capture timestamp, the rep's coordinates, and the reverse-geocoded address when available.

#### Scenario: Address lookup unavailable
- **WHEN** reverse geocoding fails during capture
- **THEN** the photo is still saved with target name, timestamp, and coordinates in the band

### Requirement: Photo size limit
The stored photo SHALL be a JPEG no wider than 1280 pixels.

#### Scenario: High-resolution camera
- **WHEN** the device camera produces a 4000-pixel-wide frame
- **THEN** the stored photo is 1280 pixels wide or less

### Requirement: Photo capture metadata
For the proof photo the system SHALL record, on the file and on the visit: proof type `Photo`, the server time of upload, the rep's coordinates at capture, and a SHA-256 hash computed on the server from the stored image bytes.

#### Scenario: Photo uploaded
- **WHEN** a rep confirms the proof photo
- **THEN** the file and the visit both show proof type `Photo`, capture time, capture location, and a 64-character SHA-256 hash

### Requirement: Duplicate photo detection
When a visit's proof photo hash matches the photo hash of any other visit, the system SHALL flag the visit as having a duplicate photo.

#### Scenario: Same image submitted twice
- **WHEN** the image bytes uploaded for visit B are identical to those of visit A
- **THEN** visit B is flagged as a duplicate photo

#### Scenario: Unique image
- **WHEN** no other visit has the same photo hash
- **THEN** the duplicate-photo flag is false

### Requirement: Client signature capture
The client's contact person SHALL be able to sign on the rep's device. The system SHALL store the signature as a file with proof type `Signature` linked to the visit, and record the signer name (defaulting to the visit contact or Lead name, editable), the server time, and the rep's coordinates.

#### Scenario: Client signs
- **WHEN** the client signs and the rep confirms
- **THEN** a `Signature` file is linked to the visit
- **AND** the visit records signer name, signature time, signature location, and the signature's distance from the check-in location

#### Scenario: Blank pad
- **WHEN** the rep confirms without any strokes on the pad
- **THEN** the signature is not saved and the rep is asked to capture a signature

### Requirement: Signature watermark
The stored signature image SHALL carry a burned-in line with the signer name, target name, timestamp, and coordinates.

#### Scenario: Signature saved
- **WHEN** a signature is stored
- **THEN** the image shows the signer name, target name, timestamp, and coordinates

### Requirement: Signature declined path
When the client will not or cannot sign, the rep SHALL record a declined reason (`Client Declined to Sign`, `Signer Not Available`, `Other`) instead of a signature. A visit SHALL NOT have both a signature and a declined reason.

#### Scenario: Client declines
- **WHEN** the rep selects `Client Declined to Sign`
- **THEN** the visit records the declined reason and no signature file

#### Scenario: Signature after decline
- **WHEN** a declined reason was recorded and the client then signs
- **THEN** the signature is stored and the declined reason is cleared

### Requirement: Proof visible to managers
Proof files SHALL be visible to anyone who can see the visit, and SHALL NOT be deletable by the rep after the visit is completed.

#### Scenario: Rep deletes proof after check-out
- **WHEN** a rep attempts to delete the proof photo of a completed visit
- **THEN** the deletion is rejected
