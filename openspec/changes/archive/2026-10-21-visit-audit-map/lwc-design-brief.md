# LWC Design Brief: Manager Visit Audit Map (`visitAuditMap`)

Handoff for the **Design Agent**. It defines *what* the audit map LWC must let users see, which data and server calls the component has, and the visual/layout constraints. Layout, visual hierarchy, marker styling, card composition, and micro-interactions are the Design Agent's job.

- Behavior source of truth: `specs/visit-audit-map/spec.md`.
- Server contract & DTO: `design.md` § D2.
- Parent record page: `Visit_Form_Record_Page` (FlexiPage).

---

## 1. Users and Context

| | |
|---|---|
| Primary user | Sales Manager / Team Lead auditing sales rep field visits on desktop and mobile |
| Secondary user | Sales Rep viewing their completed/in-progress visit spatial pins (without seeing manager audit flags or verification tier) |
| Device | Desktop Salesforce Lightning Experience + Salesforce Mobile App (iOS / Android) |
| Language | Bahasa Indonesia |

Design priorities:
1. **Immediate spatial orientation**: Clear distinction between Target, Check-In, Check-Out, Photo, and Signature pins.
2. **High-contrast anomaly visibility**: Instant visual callout if a visit is off-site, short, has duplicate photos, or suspected AI manipulation.
3. **Role-aware disclosure**: Seamless visual adaptation when viewed by a rep (pins only) vs manager (pins + badges + verification summary).
4. **Mobile fluidity**: Smooth panning/zooming and touch targets on phone form factors.

---

## 2. Placement

Exposed to `lightning__RecordPage` for `Visit_Form__c`.
Positioned prominently in the main region of `Visit_Form_Record_Page`. Must look balanced on both desktop wide displays and mobile single-column views (360–430px).

---

## 3. Data Flow & Wire Contract

```
                     Record Page Loads (recordId = Visit_Form__c.Id)
                                      |
                           visitAuditMap Initialises
                                      |
                      VisitAuditController.getVisitAuditData(recordId)
                                      |
                      +---------------+---------------+
                      |                               |
              [isManagerView = true]        [isManagerView = false (Rep)]
                      |                               |
         +------------+------------+                  |
         |                         |                  |
   Anomaly Badges           Verification Panel        |
   - Off-site               - Tier Badge (Color)      |
   - Short Visit            - Score Summary           |
   - Duplicate Photo        - Fraud Reasons Chips     |
   - AI Injection           - AI Audit Summary        |
         |                         |                  |
         +------------+------------+                  |
                      |                               |
                      v                               v
               lightning-map                   lightning-map
           (Up to 5 Markers)               (Up to 5 Markers)
            Target, In, Out,                Target, In, Out,
            Photo, Signature                Photo, Signature
```

---

## 4. UI Elements & Content Breakdown

### A. Anomaly Alert Badges Banner (Top)
Renders when any anomaly flag is present.
- **Outside Geofence**: Amber/Red badge. Label: *"Check-In di Luar Geofence"* (+ exception reason text if available).
- **Short Visit**: Amber badge. Label: *"Kunjungan Singkat (< 10 mnt)"*.
- **Duplicate Photo**: Red badge. Label: *"Foto Terindikasi Duplikat"*.
- **Missing Check-Out GPS**: Amber badge. Label: *"Lokasi Check-Out Tidak Ditemukan"*.
- **AI Prompt Injection** (Manager only): Red badge. Label: *"Manipulasi Prompt AI Terdeteksi"*.

### B. Spatial Audit Map (`<lightning-map>`)
Interactive map rendering up to 5 markers:
1. **Target Pin** (Blue / Target icon): Customer office/site. Title: Target name. Description: Address + Location Source.
2. **Check-In Pin** (Green / Standard check-in icon): Where rep tapped Check-In. Title: Check-In. Description: Time, Distance to Target (m), GPS Accuracy (±m), Reverse-geocoded address.
3. **Check-Out Pin** (Navy / Check-out icon): Where rep completed check-out. Omitted if missing GPS. Description: Time, Duration (mins), Distance from Check-In (m), Reverse-geocoded address.
4. **Photo Capture Pin** (Purple / Camera icon): Coordinates where proof photo was taken. Omitted if unavailable. Description: Capture timestamp, SHA-256 verification indicator.
5. **Signature Capture Pin** (Teal / Signature icon): Coordinates where client signed. Omitted if signature declined or unavailable. Description: Signer Name, Capture timestamp, Distance from Check-In (m).

### C. Manager Verification Panel (Side or Below Map)
Rendered **only** when `isManagerView == true`.
1. **Tier Status Header**:
   - `Verified`: Emerald Green badge (*Terverifikasi*) with checkmark.
   - `Coaching Needed`: Warm Amber badge (*Perlu Pembinaan*) with warning icon.
   - `Flagged for Investigation`: Deep Crimson badge (*Perlu Investigasi*) with alert icon.
2. **Score Chips**:
   - Total Visit Score (e.g. `89/100`)
   - Telemetry Score (e.g. `45/50`)
3. **Fraud Reasons Tag Cloud**:
   - List of fraud flag reasons rendered as discrete pills (e.g., *"Foto duplikat"*, *"Check-in luar lokasi & kunjungan singkat"*).
4. **AI Audit Summary Box**:
   - Light gray/neutral card containing the Indonesian narrative generated by AI analysis explaining why the visit received its scores.
5. **Investigation Review State**:
   - Display current `Investigation_Status__c` (*Status Investigasi*) and `Investigation_Notes__c` (*Catatan Investigasi*). Note: Editing remains on the standard page layout; this display is read-only.

---

## 5. Visual States to Cover

1. **Loading State**: Clean SLDS skeleton or spinner while wire loads.
2. **Full Data State (Manager)**: Map with 5 pins, anomaly badges banner, and verification summary panel.
3. **Rep View State**: Map with pins and basic telemetry badges; verification panel completely omitted.
4. **Partial Pins State**: Some pins missing (e.g., signature declined, photo location off, check-out GPS missing) — map auto-centers on available markers without visual errors.
5. **In-Progress State**: Visit still active (no check-out pin, no AI scoring yet) — displays available check-in/photo pins gracefully.
6. **Error / Empty State**: If record load fails, displays user-friendly Indonesian error message with illustration or alert toast.

---

## 6. Constraints & Guidelines

- **SLDS2 Styling**: Use semantic CSS tokens (`--slds-g-color-*`) and Taman Safari palette (Leaf Green `#82BB3A`, Deep Forest `#11532F`, Terracotta `#D26E4B`).
- **All Copy via Custom Labels**: Author all user-visible text in `CustomLabels.labels-meta.xml` with prefix `FV_AuditMap_` or `FV_Badge_` in Bahasa Indonesia.
- **Strict Read-Only**: Zero input controls, buttons, or mutation logic.
- **Accessibility (WCAG 2.1 AA)**: Color is never the sole indicator of status (always pair color with icons and descriptive text).

---

## 7. Expected Deliverables from Design Agent

1. **Component Hierarchy**: Structure of `visitAuditMap` (and any subcomponents).
2. **Desktop & Mobile Wireframes**: ASCII or visual wireframes illustrating layout, badge positioning, map sizing, and panel flow.
3. **Marker Config Matrix**: Icons, colors, titles, and descriptions passed to `lightning-map`.
4. **Custom Labels Catalog**: Complete inventory of Indonesian label keys and values.
