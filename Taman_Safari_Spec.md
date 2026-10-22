# Technical & Functional Specification: B2B Field Sales & Canvassing Engine
**Date:** 2026-10-18 
**Client:** Taman Safari Indonesia (Corporate B2B Sales)  
**Target Platform:** Salesforce Sales Cloud (Salesforce Mobile App & Desktop Browser)  
**Objective:** Turn ~100 corporate sales reps into a structured revenue engine by tracking field canvassing, enforcing visit governance (geofencing, duration, photo authenticity), capturing structured BANT + Package requirements, automating pipeline creation, and auditing form quality via AI scoring.

---

## 1. System Architecture Overview
┌─────────────────────────────────────────────────────────────────────────┐
│                  Salesforce Mobile App / Browser                        │
│                                                                         │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │ LWC 1: Field Canvassing & Visit Form (Mobile Launchpad / Home)    │  │
│  │  • 4-State Stateful Workflow (Pre-Check -> Active -> BANT -> Out) │  │
│  │  • Location API (getLocationService + navigator.geolocation)  │  │
│  │  • Client-Side EXIF Reader + SHA-256 Hash + Canvas Compression    │  │
│  │  • Dynamic BANT & Package Pills UI (SLDS)                         │  │
│  └─────────────────────────────────┬─────────────────────────────────┘  │
│                                    │                                    │
│  ┌─────────────────────────────────┴─────────────────────────────────┐  │
│  │ LWC 2: Manager Visit Audit Map (On Visit_Form__c Record Page)   │  │
│  │  • Plots 4 Pins: Target Address, Check-In, Check-Out, Photo EXIF  │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└────────────────────────────────────┼────────────────────────────────────┘
│
@AuraEnabled Apex Controllers
│
▼
┌─────────────────────────────────────────────────────────────────────────┐
│                           Salesforce Platform                           │
│                                                                         │
│  • Custom Metadata: Field_Sales_Config__mdt (Org-Level Governance)    │
│  • Custom Object: Visit_Form__c (Stateful Check-In/Out, BANT, Audit)  │
│  • Standard Objects: Lead, Account, Contact, Opportunity, Event│
│  • Files: ContentVersion (with custom EXIF/Hash fields) & CDLink    │
│  • Automation: Record-Triggered Flow + Prompt Builder (AI Quality Score)│
└─────────────────────────────────────────────────────────────────────────┘

---

## 2. Org-Level Governance Configuration (`Field_Sales_Config__mdt`)

The coding agent must implement a **Custom Metadata Type** (or Hierarchy Custom Setting) named `Field_Sales_Config__mdt` so Salesforce Admins can adjust governance rules at the **Org level** without modifying code:

| Field API Name | Data Type | Default Value | Description |
| :--- | :--- | :--- | :--- |
| `Max_Geofence_Radius_Meters__c` | Number(5,0) | `300` | Maximum allowed distance (in meters) between rep GPS and target address to be considered "On-Site". |
| `Allow_Outside_Geofence_CheckIn__c` | Checkbox | `true` | **Org-Level Switch:**<br>• `true`: Soft warning modal + requires exception reason + impacts AI score.<br>• `false`: Hard block (prevents check-in outside radius). |
| `Min_Visit_Duration_Minutes__c` | Number(3,0) | `10` | Minimum expected visit duration in minutes before Check-Out. |
| `AI_Alert_Score_Threshold__c` | Number(3,0) | `55` | Visits scoring below this threshold automatically flag the record and notify the Sales Manager. |

---

## 3. Data Model & Schema Specifications

### 3.1 Prerequisite Validation on Standard Objects (`Lead`, `Account`, `Contact`)
* **Address Requirement:** Target records (`Lead.Address`, `Account.BillingAddress` / `ShippingAddress`, or `Contact.MailingAddress`) must not be empty and must contain valid Geolocation coordinates (`Latitude` & `Longitude`) to calculate geofence distance.
* **Fallback Mechanism:** If a target record has a text address but Salesforce asynchronous geocoding has not yet populated `Latitude`/`Longitude`, the LWC must allow the rep to either geocode/pin the location or update the address before Check-In.

### 3.2 Custom Fields on `ContentVersion` (File Storage)
*Note: `ContentDocument` does not support custom fields. Custom metadata must be stored on `ContentVersion` and mirrored onto `Visit_Form__c`.*
* `Photo_Taken_Date_EXIF__c` (Date/Time) — Extracted from raw file EXIF `DateTimeOriginal` (or `file.lastModified` fallback).
* `Photo_Location_EXIF__c` (Geolocation) — Extracted from raw file EXIF `GPSLatitude` and `GPSLongitude`.
* `Image_SHA256_Hash__c` (Text, 64) — Cryptographic SHA-256 fingerprint of the raw image binary to detect duplicate/reused photos across visits.

### 3.3 Custom Object: `Visit_Form__c`

#### A. Relationships & Visit Context
| Field API Name | Data Type | Description |
| :--- | :--- | :--- |
| `Target_Type__c` | Picklist | `Account_Contact`, `Lead` |
| `Account__c` | Lookup (`Account`) | Populated when visiting an existing Account (or after Lead conversion). |
| `Contact__c` | Lookup (`Contact`) | The specific PIC met during the visit (Required if `Target_Type__c = Account_Contact`). |
| `Lead__c` | Lookup (`Lead`) | Populated when canvassing a Lead. |
| `Opportunity__c` | Lookup (`Opportunity`) | Populated if linked to an existing Opportunity (Follow-Up) or newly created Opportunity upon Check-Out. |
| `Visit_Purpose__c` | Picklist | `Initial Canvassing / Discovery`, `Follow-Up / Proposal Review`, `Final Confirmation / Contracting` |
| `Status__c` | Picklist | `In Progress` (Created at Check-In), `Completed` (Updated at Check-Out), `Cancelled` |

#### B. Check-In / Check-Out & Geofence Telemetry
| Field API Name | Data Type | Description |
| :--- | :--- | :--- |
| `Check_In_Time__c` | Date/Time | Server timestamp when Check-In is executed. |
| `Check_Out_Time__c` | Date/Time | Server timestamp when Check-Out is executed. |
| `Visit_Duration_Minutes__c` | Number(5,0) | Calculated in Apex upon Check-Out: `(Check_Out_Time__c - Check_In_Time__c)` in minutes. |
| `Is_Short_Visit__c` | Checkbox | `true` if `Visit_Duration_Minutes__c < Min_Visit_Duration_Minutes__c` (10 mins). |
| `Check_In_Location__c` | Geolocation | Rep's coordinates at Check-In. |
| `Check_Out_Location__c` | Geolocation | Rep's coordinates at Check-Out. |
| `Check_In_Distance_Meters__c` | Number(8,2) | Distance (Haversine) between `Check_In_Location__c` and Target Address. |
| `Check_Out_Distance_Meters__c` | Number(8,2) | Distance (Haversine) between `Check_Out_Location__c` and Target Address. |
| `Is_Outside_Geofence__c` | Checkbox | `true` if `Check_In_Distance_Meters__c > Max_Geofence_Radius_Meters__c` (300m). |
| `Geofence_Exception_Reason__c` | Picklist | `Weak GPS / Indoor Tower`, `Met at External Cafe/Restaurant`, `Different Branch/Building`. Required if `Is_Outside_Geofence__c = true`. |

#### C. Photo Authenticity & Compliance Mirror Fields
| Field API Name | Data Type | Description |
| :--- | :--- | :--- |
| `Photo_Taken_Date_EXIF__c` | Date/Time | Mirrored from `ContentVersion`. |
| `Photo_Location_EXIF__c` | Geolocation | Mirrored from `ContentVersion` (Used by Manager Audit Map LWC). |
| `Image_SHA256_Hash__c` | Text(64) | Mirrored from `ContentVersion`. |
| `Is_Duplicate_Photo__c` | Checkbox | `true` if `Image_SHA256_Hash__c` matches any previous `Visit_Form__c` or `ContentVersion`. |
| `Is_Old_Photo__c` | Checkbox | `true` if `Photo_Taken_Date_EXIF__c` is older than `Check_In_Time__c` by more than 15 minutes. |
| `UU_PDP_Consent__c` | Checkbox | Confirms client consent for contact data & visit logging under Indonesia's Personal Data Protection Law (UU PDP No. 27/2022). |

#### D. Structured BANT & Taman Safari Package Fields
| BANT Pillar | Field API Name | Data Type | Picklist Values / Validation |
| :--- | :--- | :--- | :--- |
| **Need** | `Preferred_Park_Location__c` | Picklist | `Taman Safari Bogor`, `Taman Safari Prigen`, `Taman Safari Bali`, `Beach Safari Batang`, `Solo Safari`, `Multiple / Undecided` |
| **Need** | `Event_Type__c` | Picklist | `Team Building`, `Family Gathering`, `Corporate Meeting`, `Other` |
| **Need** | `Interested_Packages__c` | Multi-Select Picklist | `Tickets`, `Hotel`, `Catering`, `Venue` |
| **Need** | `Estimated_Pax__c` | Number(6,0) | Estimated number of corporate event participants. |
| **Budget** | `Estimated_Budget_Per_Pax__c`| Picklist | `< IDR 500k`, `IDR 500k - 1M`, `> IDR 1M` |
| **Budget** | `Total_Estimated_Budget__c` | Currency(18,0)| Estimated total event value in IDR. |
| **Budget** | `Budget_Status__c` | Picklist | `Approved / Allocated`, `In Planning / Pending`, `No Budget Yet` |
| **Authority** | `PIC_Department__c` | Picklist | `HR (Human Resources)`, `GA (General Affairs)`, `Procurement`, `Event Committee (Panitia)`, `Executive / Board` |
| **Authority** | `Decision_Role__c` | Picklist | `Decision Maker`, `Influencer / Committee`, `Gatekeeper` |
| **Authority** | `Final_Approver_Identified__c`| Checkbox | Whether the final budget signer has been identified. |
| **Timeline** | `Target_Event_Date__c` | Date | Projected date of the corporate event. |
| **Timeline** | `Preferred_Day_Type__c` | Picklist | `Weekday (Mon-Thu)`, `Weekend (Fri-Sun)` |
| **Timeline** | `Booking_Urgency__c` | Picklist | `This Month`, `This Quarter`, `Next Quarter`, `Next Year` |
| **Summary** | `Meeting_Summary__c` | Long Text Area | Rep's detailed summary of the meeting outcome and next steps. |

#### E. AI Scoring & Manager Investigation Fields
| Field API Name | Data Type | Description |
| :--- | :--- | :--- |
| `Telemetry_Score__c` | Number(3,0) | 0–50 score calculated deterministically by Apex at Check-Out. |
| `AI_Consistency_Score__c` | Number(3,0) | 0–20 score returned by AI evaluating BANT vs. Package vs. Summary logic. |
| `AI_Summary_Score__c` | Number(3,0) | 0–30 score returned by AI evaluating depth and authenticity of `Meeting_Summary__c`. |
| `Total_Visit_Score__c` | Formula(Number)| `Telemetry_Score__c + AI_Consistency_Score__c + AI_Summary_Score__c` (0–100). |
| `AI_Audit_Summary__c` | Long Text Area | AI-generated explanation of the score and any detected red flags for the manager. |
| `Visit_Verification_Tier__c` | Picklist | `Verified (75-100)`, `Coaching Needed (55-74)`, `Flagged for Investigation (0-54)` |
| `Investigation_Status__c` | Picklist | `Not Required`, `Pending Manager Review`, `Excused / Valid`, `Rejected / Fake Visit` |

---

## 4. LWC Functional Workflow (For the LWC Design & Coding Agent)

### Placement & Targets
* Expose LWC to `lightning__AppPage`, `lightning__HomePage`, `lightning__Tab` (for primary mobile navigation bar access), and `lightning__RecordPage` (to launch directly from an `Account` or `Lead` page with auto-populated `recordId`).
* **State Persistence:** On `connectedCallback()`, the LWC must query Apex to check if the logged-in user (`UserInfo.getUserId()`) currently has an open `Visit_Form__c` record where `Status__c = 'In Progress'`. If found, bypass State 1 and resume directly in State 2/3 with the active elapsed timer.

### State 1: Target Selection & Geofence Pre-Check (Before Check-In)
1. **Target Selector:** Toggle between **Existing Account/Contact** or **Lead**.
2. **Address Verification:** Queries the target's coordinates (`Account.BillingLatitude/Longitude`, `Account.ShippingLatitude/Longitude`, `Contact.MailingLatitude/Longitude`, or `Lead.Latitude/Longitude`). If coordinates are missing, blocks check-in and prompts the rep to update/pin the address first.
3. **Geofence Evaluation upon Tapping `[ Check In ]`:**
   * LWC acquires current coordinates via `getLocationService()` (from `lightning/mobileCapabilities`) with fallback to `navigator.geolocation`.
   * Computes minimum distance to the target's registered address(es).
   * **Case A (`Distance <= 300m`):** Immediately invokes Apex to create `Visit_Form__c` (`Status__c = 'In Progress'`, `Is_Outside_Geofence__c = false`).
   * **Case B (`Distance > 300m` AND `Allow_Outside_Geofence_CheckIn__c == false`):** Shows an error modal blocking check-in.
   * **Case C (`Distance > 300m` AND `Allow_Outside_Geofence_CheckIn__c == true`):** Opens a warning confirmation modal showing the exact distance, warning that off-site check-in lowers the Visit Score, and requiring the user to select a `Geofence_Exception_Reason__c` pill before clicking **Confirm Check-In**.

### State 2: Active Visit Telemetry Bar, Context & Photo Capture
1. **Top Telemetry Status Bar (Compact Badges):**
   * Displays live elapsed timer (`MM:SS` counting up from `Check_In_Time__c`).
   * Displays Location Status Pill: `🟢 GPS Verified (XXm)` or `🟠 Off-Site Check-In (XXXm)`.
2. **Visit Purpose & Contact Selection:**
   * If visiting an `Account`, user selects an existing `Contact` or taps **"+ Quick Create Contact"** (capturing Name, Mobile, Email, Department, Role).
   * User selects `Visit_Purpose__c`:
     * `Initial Canvassing / Discovery`
     * `Follow-Up / Proposal Review` (Displays a dropdown of open `Opportunities` on the Account; selecting one pre-populates existing BANT fields so the rep only updates changes).
     * `Final Confirmation / Contracting` (Collapses non-essential BANT discovery fields).
3. **Photo Capture, EXIF Extraction & Compression Pipeline:**
   * Input uses `accept="image/*" capture="environment"`.
   * **Step 1 (Raw File Audit in JS):** Before altering the file, read the raw `ArrayBuffer` to:
     * Compute `SHA-256` hash (`crypto.subtle.digest`).
     * Parse EXIF headers (`DateTimeOriginal`, `GPSLatitude`, `GPSLongitude`), falling back to `file.lastModified` if OS stripped EXIF.
   * **Step 2 (Canvas Compression & Watermark in JS):** Draw image onto an HTML5 `<canvas>` (max width `1280px`, JPEG quality `0.7` to stay well under Apex's 6MB heap limit). Burn a bottom watermark band onto the canvas showing: `[Target Name] | [ISO Timestamp] | [Check-In Lat, Long]`.
   * **Step 3 (Upload):** Send compressed Base64 + extracted EXIF metadata + SHA-256 hash to Apex to create `ContentVersion` and link via `ContentDocumentLink`.

### State 3: Dynamic BANT & Package Qualification Form
* Uses mobile-friendly **SLDS Pill/Button Groups** instead of tiny dropdowns wherever possible (e.g., multi-select pills for `Tickets`, `Hotel`, `Catering`, `Venue`; toggle pills for `Weekday` vs `Weekend`).
* Includes the `Meeting_Summary__c` text area and `UU_PDP_Consent__c` checkbox.

### State 4: Check-Out Duration Validation & Pipeline Bridge
1. **Pipeline Action Selector:**
   * If `Target_Type__c == 'Lead'` -> Checkbox: **"Convert Lead to Account, Contact & Opportunity"**.
   * If `Target_Type__c == 'Account_Contact'` (Initial Visit) -> Checkbox: **"Create New Opportunity"**.
   * If `Visit_Purpose__c == 'Follow-Up'` -> Dropdown to update the linked `Opportunity.StageName` and `Amount`.
2. **Check-Out Execution (`[ Complete Visit & Check Out ]`):**
   * Captures current Check-Out GPS coordinates.
   * Checks elapsed time (`Now - Check_In_Time__c`):
     * **If `< 10 Minutes`:** Displays a **Short Visit Warning Modal** stating that checking out under 10 minutes will flag the visit as a Short Visit (`Is_Short_Visit__c = true`) and penalize the Visit Score. User can click **Cancel** (to stay in the meeting) or **Confirm Early Check-Out**.
     * **If `>= 10 Minutes`:** Proceeds immediately to Apex Check-Out transaction.

---

## 5. Backend Apex & Automation Logic (For the Apex Coding Agent)

### 5.1 Check-Out Transaction (`completeVisitCheckOut`)
When the rep confirms Check-Out, the Apex controller executes the following operations:
1. **Server-Side Duration & Distance Calculation:**
   * Sets `Check_Out_Time__c = System.now()`.
   * Calculates `Visit_Duration_Minutes__c` using server timestamps (preventing client clock tampering).
   * Sets `Is_Short_Visit__c = (Visit_Duration_Minutes__c < config.Min_Visit_Duration_Minutes__c)`.
   * Calculates `Check_Out_Distance_Meters__c`.
2. **Photo Fraud Check:**
   * Queries existing `Visit_Form__c` records (`WHERE Id != :currentVisitId AND Image_SHA256_Hash__c = :photoHash LIMIT 1`). If found, sets `Is_Duplicate_Photo__c = true`.
   * Checks if `Photo_Taken_Date_EXIF__c < Check_In_Time__c.addMinutes(-15)`. If true, sets `Is_Old_Photo__c = true`.
3. **Standard Activity Logging (`Event`):**
   * Inserts a standard Salesforce `Event` record (`StartDateTime = Check_In_Time__c`, `EndDateTime = Check_Out_Time__c`, `Subject = 'Field Visit: ' + Visit_Purpose__c`, `Description = Meeting_Summary__c`) linked to `WhatId` (`AccountId` or `OpportunityId`) and `WhoId` (`ContactId` or `LeadId`).
4. **Pipeline Automation (`LeadConvert` / `Opportunity` DML):**
   * If **Convert Lead** is checked: Uses `Database.LeadConvert` to convert the `Lead` into `Account`, `Contact`, and `Opportunity`, then updates `Visit_Form__c` with the new `Account__c`, `Contact__c`, and `Opportunity__c` IDs.
   * If **Create Opportunity** is checked: Inserts a new `Opportunity` mapped from the BANT fields (`Amount = Total_Estimated_Budget__c`, `CloseDate = Target_Event_Date__c`, `StageName = 'Qualification'`, plus package details) and links `Opportunity__c`.
   * If **Update Opportunity** is selected: Updates the linked Opportunity's stage, amount, and close date.

### 5.2 Hybrid Scoring Engine (50 Pts Telemetry + 50 Pts AI)

#### Part 1: Deterministic Telemetry Score (0–50 Points in Apex)
* **Location Integrity (Max 20 pts):**
  * `20 pts`: `Is_Outside_Geofence__c == false` AND `Check_Out_Distance_Meters__c <= 300`.
  * `12 pts`: `Is_Outside_Geofence__c == true` with valid `Geofence_Exception_Reason__c`, AND Check-Out location is within 300m of Check-In location.
  * `5 pts`: Check-In `> 1000m` away OR "Drive-By" detected (Check-In within 300m, but Check-Out is `> 1000m` away).
* **Meeting Duration (Max 15 pts):**
  * `15 pts`: `Visit_Duration_Minutes__c >= 15` (or `>= 10` if `Visit_Purpose__c == 'Final Confirmation / Contracting'`).
  * `10 pts`: `Visit_Duration_Minutes__c` between `10` and `14`.
  * `0 pts`: `Is_Short_Visit__c == true` (`< 10 mins`).
* **Physical Proof & Compliance (Max 15 pts):**
  * `10 pts`: Photo uploaded, `Is_Duplicate_Photo__c == false`, `Is_Old_Photo__c == false`. (Deduct 5 pts if EXIF date/GPS headers were missing).
  * `0 pts` (+ Immediate Investigation Flag): If no photo, or `Is_Duplicate_Photo__c == true`, or `Is_Old_Photo__c == true`.
  * `5 pts`: Valid `Contact__c` (or `Lead__c`) with Phone/Email populated AND `UU_PDP_Consent__c == true`.

#### Part 2: AI Semantic Evaluation (0–50 Points via Asynchronous Flow / Prompt Builder)
Triggered asynchronously after `Visit_Form__c` status changes to `Completed`:
* Invokes Salesforce Prompt Builder (or LLM API) with the structured BANT fields, `Visit_Purpose__c`, and `Meeting_Summary__c`.
* **AI Scoring Criteria:**
  1. `AI_Consistency_Score__c` (`0–20 pts`): Verifies that selected packages (`Tickets`, `Hotel`, `Catering`, `Venue`), `Estimated_Pax__c`, and `Total_Estimated_Budget__c` align logically with `Meeting_Summary__c`.
  2. `AI_Summary_Score__c` (`0–30 pts`): Evaluates note quality relative to `Visit_Purpose__c`. Rewards specific discovery details for `Initial Canvassing`, progression updates for `Follow-Up`, and concise PO/contract confirmation for `Final Confirmation`. Heavily penalizes (`0–5 pts`) generic filler or copy-pasted text.
  3. `AI_Audit_Summary__c`: Concise assessment + bulleted red flags for the manager.

#### Part 3: Automatic Routing & Escalation Rules
* **🟢 Verified (`Total_Visit_Score__c >= 75` and no fraud flags):**
  * Sets `Visit_Verification_Tier__c = 'Verified (75-100)'`, `Investigation_Status__c = 'Not Required'`.
* **🟡 Coaching Needed (`Total_Visit_Score__c` between `55` and `74`):**
  * Sets `Visit_Verification_Tier__c = 'Coaching Needed (55-74)'`. Surfaces on the Manager's Weekly Coaching Report.
* **🔴 Flagged for Investigation (`Total_Visit_Score__c < 55` OR `Is_Duplicate_Photo__c == true` OR `Is_Old_Photo__c == true` OR (`Is_Outside_Geofence__c == true` AND `Is_Short_Visit__c == true`)):**
  * Sets `Visit_Verification_Tier__c = 'Flagged for Investigation (0-54)'`.
  * Sets `Investigation_Status__c = 'Pending Manager Review'`.
  * Sends Custom Notification + Email to the rep's `Owner.ManagerId` with a direct link to the `Visit_Form__c` record and the `AI_Audit_Summary__c`.

---

## 6. Manager Visit Audit Map LWC Specification

Create a lightweight companion LWC (`visitAuditMap`) exposed to `lightning__RecordPage` for the `Visit_Form__c` object:
* Uses standard `<lightning-map>` to render up to **4 distinct markers** on a single map view:
  1. **Target Office Address:** Coordinates from the parent `Account`, `Contact`, or `Lead`.
  2. **Rep Check-In Location:** `Check_In_Location__c` (with timestamp and distance in description).
  3. **Rep Check-Out Location:** `Check_Out_Location__c` (with timestamp and duration in description).
  4. **Photo EXIF Location:** `Photo_Location_EXIF__c` (with `Photo_Taken_Date_EXIF__c` and SHA-256 verification status in description).
* Displays visual alert badges at the top of the map if `Is_Duplicate_Photo__c`, `Is_Old_Photo__c`, `Is_Outside_Geofence__c`, or `Is_Short_Visit__c` is `true`.