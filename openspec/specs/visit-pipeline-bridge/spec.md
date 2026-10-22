# visit-pipeline-bridge Specification

## Purpose
Turns a completed visit into standard Salesforce activity and pipeline records — an Event, a converted Lead, or a new or updated Opportunity — in the same step as check-out.

## Requirements

### Requirement: Activity logged on completion
On check-out the system SHALL create an Event owned by the rep with start time equal to check-in time, end time equal to check-out time, subject `Field Visit: <purpose>`, and description equal to the meeting summary. The visit SHALL reference that Event.

#### Scenario: Account visit with contact
- **WHEN** a rep completes a visit to an Account with a Contact and no Opportunity
- **THEN** an Event is created related to the Account and the Contact
- **AND** the visit references the Event

#### Scenario: Visit linked to an Opportunity
- **WHEN** a completed visit is linked to an Opportunity
- **THEN** the Event is related to the Opportunity and the Contact

#### Scenario: Lead visit without conversion
- **WHEN** a rep completes a Lead visit without converting
- **THEN** the Event is related to the Lead

### Requirement: Lead conversion at check-out
For a `Lead` visit, the rep SHALL be able to choose "Convert Lead to Account, Contact & Opportunity". On check-out the system SHALL convert the Lead, link the resulting Account, Contact, and Opportunity to the visit, change target type to `Account_Contact`, and relate the Event to the new Opportunity and Contact.

#### Scenario: Conversion selected
- **WHEN** a rep completes a Lead visit with conversion selected
- **THEN** the Lead is converted
- **AND** the visit links the new Account, Contact, and Opportunity
- **AND** the Opportunity carries the visit's qualification values

### Requirement: Opportunity creation at check-out
For an `Account_Contact` visit with no linked Opportunity, the rep SHALL be able to choose "Create New Opportunity". The system SHALL create an Opportunity on the Account with stage `Qualification`, amount from total estimated budget, close date from target event date, and the visit's package, pax, park, and event-type values, add the Contact as a contact role, and link it to the visit.

#### Scenario: Create opportunity
- **WHEN** a rep completes an Account visit with "Create New Opportunity", budget IDR 75,000,000 and target event date 2027-02-14
- **THEN** an Opportunity exists on the Account at stage `Qualification`, amount IDR 75,000,000, close date 2027-02-14
- **AND** the visit's Contact is a contact role on it

#### Scenario: Missing target event date
- **WHEN** "Create New Opportunity" is selected and target event date is blank
- **THEN** check-out is rejected and the rep is asked for a target event date

### Requirement: Opportunity update at check-out
For a visit linked to an existing Opportunity, the rep SHALL be able to update its stage (any active stage, including closed stages), amount, and close date. The system SHALL apply those updates on check-out.

#### Scenario: Final confirmation closes the deal
- **WHEN** a final-confirmation visit sets the linked Opportunity's stage to `Closed Won` and amount to IDR 90,000,000
- **THEN** the Opportunity is updated to `Closed Won` with amount IDR 90,000,000

### Requirement: Check-out is all-or-nothing
Check-out, activity logging, and the selected pipeline action SHALL succeed or fail together. On failure the visit SHALL stay `In Progress` with its data intact, and the rep SHALL see the reason.

#### Scenario: Lead conversion blocked by duplicate rule
- **WHEN** Lead conversion fails because of a duplicate rule
- **THEN** no Event, Account, Contact, or Opportunity is created
- **AND** the visit remains `In Progress`
- **AND** the rep sees the duplicate-rule message

### Requirement: Pipeline actions respect user permissions
Pipeline actions SHALL run with the rep's record access and object permissions; an action the rep could not perform manually SHALL fail with a clear message.

#### Scenario: Rep lacks access to the Opportunity
- **WHEN** a rep tries to update an Opportunity they cannot edit
- **THEN** check-out is rejected with an access message
