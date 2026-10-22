# visit-qualification Specification

## Purpose
Captures who the rep met, why, and a structured BANT and Taman Safari package picture of the opportunity, so every visit produces comparable, reportable qualification data.

## Requirements

### Requirement: Contact person for Account visits
For target type `Account_Contact`, the rep SHALL select one Contact of the target Account as the person met, or quick-create a new Contact under that Account with name, mobile, email, department, and role. For target type `Lead`, the Lead SHALL be the person met.

#### Scenario: Select existing contact
- **WHEN** a rep visiting an Account selects one of its Contacts
- **THEN** that Contact is linked to the visit

#### Scenario: Quick-create contact
- **WHEN** a rep quick-creates a Contact with name and mobile number
- **THEN** a Contact is created under the target Account and linked to the visit

#### Scenario: Contact from another Account
- **WHEN** a request links a Contact that belongs to a different Account
- **THEN** the request is rejected

### Requirement: Visit purpose
Each visit SHALL have one purpose: `Initial Canvassing / Discovery`, `Follow-Up / Proposal Review`, or `Final Confirmation / Contracting`.

#### Scenario: Purpose selected
- **WHEN** a rep selects `Follow-Up / Proposal Review`
- **THEN** the visit purpose is stored

### Requirement: Follow-up opportunity link and prefill
For a follow-up visit to an Account, the system SHALL list the Account's open Opportunities. Selecting one SHALL link it to the visit and prefill qualification fields from the most recent completed visit linked to that Opportunity, falling back to the Opportunity's amount and close date.

#### Scenario: Prior visit exists
- **WHEN** a rep links an Opportunity whose last completed visit recorded 120 pax and `Tickets`, `Catering`
- **THEN** the form is prefilled with 120 pax and `Tickets`, `Catering`

#### Scenario: No prior visit
- **WHEN** a rep links an Opportunity with no prior visits, amount IDR 60,000,000 and close date 2026-12-05
- **THEN** total estimated budget is prefilled with IDR 60,000,000 and target event date with 2026-12-05

### Requirement: Final confirmation shows essential fields only
For purpose `Final Confirmation / Contracting`, the form SHALL hide budget per pax, budget status, PIC department, decision role, final approver identified, and booking urgency. Values already recorded in those fields SHALL be kept.

#### Scenario: Hidden values preserved
- **WHEN** a final-confirmation visit is prefilled with decision role `Decision Maker`
- **THEN** the decision role field is hidden and still stores `Decision Maker`

### Requirement: Structured BANT and package fields
The system SHALL capture: preferred park, event type, interested packages (multi-select `Tickets`, `Hotel`, `Catering`, `Venue`), estimated pax, budget per pax band, total estimated budget (IDR), budget status, PIC department, decision role, final approver identified, target event date, preferred day type, and booking urgency, with the value lists in `Taman_Safari_Spec.md` §3.3D.

#### Scenario: Multiple packages
- **WHEN** a rep selects `Hotel` and `Venue`
- **THEN** the visit stores both packages

### Requirement: Qualification value validation
Estimated pax SHALL be a positive whole number, total estimated budget SHALL be zero or more, and target event date SHALL NOT be earlier than the check-in date.

#### Scenario: Negative pax
- **WHEN** a rep enters -5 pax
- **THEN** the value is rejected

#### Scenario: Event date in the past
- **WHEN** a rep enters a target event date before today
- **THEN** the value is rejected

### Requirement: Meeting summary
The rep SHALL enter a meeting summary describing the outcome and next steps; it is required for check-out.

#### Scenario: Blank summary
- **WHEN** the summary is empty or whitespace at check-out
- **THEN** check-out is rejected

### Requirement: PDP consent capture
The form SHALL show a consent statement for contact-data and visit logging under UU PDP No. 27/2022 and a checkbox the rep ticks when the client consents. Consent SHALL be optional for check-out.

#### Scenario: Consent not given
- **WHEN** the client does not consent
- **THEN** the rep can still check out and the visit records consent as false

### Requirement: Progress persists during the visit
Qualification data entered during an `In Progress` visit SHALL be saved to the visit before check-out, so it survives closing the app, losing connection after a save, or switching devices.

#### Scenario: App closed after entering BANT
- **WHEN** a rep enters pax and packages, the data is saved, and the app is closed
- **THEN** reopening the visit shows the saved pax and packages
