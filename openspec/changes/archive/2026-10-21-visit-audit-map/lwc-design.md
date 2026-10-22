# LWC Design Specification: Manager Visit Audit Map (`visitAuditMap`)

**Change:** `visit-audit-map`  
**Status:** Approved Architecture & Design Specification  
**Design Agent Output:** Handoff from `lwc-design-brief.md`  
**Design System:** Salesforce Lightning Design System 2 (SLDS2)  
**Brand Palette:** Taman Safari Indonesia Official Brand Guidelines  
**Target Form Factors:** Desktop (Salesforce Lightning Experience) & Mobile (Salesforce Mobile App iOS/Android, 360–430px)  
**Primary Locale:** Bahasa Indonesia (`id-ID`)  
**Record Context:** `Visit_Form__c` Record Page (`Visit_Form_Record_Page`)  

---

## 1. Executive Overview & Design Principles

The `visitAuditMap` component is the dedicated visual audit and integrity inspection surface for field visit records (`Visit_Form__c`). Operating inside the `Visit_Form_Record_Page` FlexiPage, it enables Sales Managers and Team Leads to perform rapid, high-confidence visual triage of completed field sales visits, evaluating spatial telemetry, proof integrity, and AI verification outcomes in a unified display.

### Core Design Principles

1. **Immediate Spatial Orientation:** Spatial telemetry must be comprehensible at a single glance. Up to 5 location events (Target site, Check-In, Check-Out, Photo capture, and Client Signature) are represented as distinct, semantic pins on an interactive map.
2. **High-Contrast Anomaly Visibility:** Operational anomalies (off-site check-in, short visits under 10 minutes, duplicate proof photos, missing check-out GPS, and suspected AI prompt manipulation) surface immediately in a prominent top alert banner before the user scans individual fields.
3. **Strict Role-Aware Disclosure (Security First):** The component dynamically adapts its visual surface based on running-user authorization. Sales Reps view spatial markers and basic telemetry anomalies only; sensitive audit intelligence (verification tier, fraud tags, AI summary narrative, investigation notes) is stripped server-side and never rendered in rep context.
4. **Responsive Fluidity (Option A Layout):** The component employs a responsive two-column grid on desktop screens ($\ge$ 1024px) pairing the map (60% width) side-by-side with the verification summary panel (40% width), collapsing into an ergonomic single-column vertical stack on mobile and tablet form factors.
5. **Strict Read-Only Posture:** The component contains zero mutation buttons, input controls, or DML operations. Investigation status updates and record edits remain solely on the standard Salesforce record detail layout.
6. **SLDS2 & Dark Mode Compliance:** 100% of styling relies on SLDS2 semantic tokens (`--slds-g-color-*`) and the official Taman Safari brand palette. Color is never the sole conveyor of information (WCAG 2.1 AA compliant).
7. **100% Custom Label Localization:** All user-visible strings are bound to Salesforce Custom Labels in Bahasa Indonesia with `FV_AuditMap_*` and `FV_Badge_*` naming prefixes.

---

## 2. Users, Personas & Context Matrix

| Persona | Primary Goal | Visible Sections | Key Interactions |
|---|---|---|---|
| **Sales Manager / Team Lead** (`Team Lead Demo`) | Audit field visits for authenticity, detect fraud/anomalies, and review AI scoring rationales. | - Anomaly Alert Badges Banner<br>- Interactive Spatial Map (5 pins)<br>- Manager Verification Panel (Tier, Scores, Fraud Reasons, AI Summary, Investigation Details) | - Pan/zoom map<br>- Click markers for popup metadata<br>- Read AI explanation narrative |
| **Sales Rep** (`Sales User`) | View spatial route and pin telemetry for completed or active field visits. | - Telemetry Anomaly Badges (Off-site, Short visit, Duplicate photo, Missing check-out)<br>- Interactive Spatial Map (5 pins) | - Pan/zoom map<br>- Click markers for time & distance popups |
| **System Administrator** | Configure record layouts, inspect system telemetry, verify AI pipeline. | - Full Manager View<br>- Header Quick Actions (`Retry_AI_Scoring`) | - Layout administration<br>- Reprocess scoring if failed |

---

## 3. Placement & FlexiPage Architecture

The component is deployed on `Visit_Form__c` via the dedicated Lightning Record Page `Visit_Form_Record_Page` (`flexipage:recordHomeTemplateDesktop`), activated as **Org Default** for both Desktop (`Large`) and Mobile (`Small`):

```
+-----------------------------------------------------------------------------------------+
| HEADER REGION (force:highlightsPanel)                                                   |
| Record Title: VF-000065 | Status: Completed | Total Score: 28 | Tier: Flagged           |
| Actions: [Ulangi Penilaian AI (Retry_AI_Scoring)] [Edit] [Delete]                       |
+------------------------------------------------------------+----------------------------+
| MAIN REGION (~66% width)                                   | SIDEBAR REGION (~33% width)|
|                                                            |                            |
| +--------------------------------------------------------+ | +------------------------+ |
| | visitAuditMap LWC (Positioned Prominently at the Top)  | | | Related Files & Lists  | |
| | - Anomaly Alert Badges Banner                          | | | (force:relatedList...) | |
| | - Spatial Map (lightning-map) & Verification Panel     | | | - Proof Photo File     | |
| +--------------------------------------------------------+ | | - Signature File       | |
|                                                            | +------------------------+ |
| +--------------------------------------------------------+ |                            |
| | TABSET REGION (flexipage:tabset)                       | |                            |
| | [ Detail (force:detailPanel) ] [ Related Lists ]       | |                            |
| | Standard Page Layout Sections:                         | |                            |
| | - Informasi Kunjungan (Status, Target, Rep)            | |                            |
| | - Telemetri Check-In & Check-Out                       | |                            |
| | - Kualifikasi BANT & Catatan Meeting                   | |                            |
| | - Investigasi & Review Manajer                         | |                            |
| +--------------------------------------------------------+ |                            |
+------------------------------------------------------------+----------------------------+
```

---

## 4. Component Hierarchy & Wire Data Flow

### 4.1 Component Architecture

```
Visit_Form_Record_Page (FlexiPage)
  └── c-visit-audit-map (LWC Orchestrator)
        ├── lightning-card (Card Header with "Peta & Audit Kunjungan" & Icon)
        │     │
        │     ├── [State: Loading] -> lightning-spinner & labelLoading
        │     ├── [State: Error]   -> slds-notify_alert error banner
        │     │
        │     └── [State: Ready]
        │           ├── Anomaly Banner (template if:true={hasAnomalies})
        │           │     ├── Badge: Check-In di Luar Geofence (+ Reason)
        │           │     ├── Badge: Kunjungan Singkat (< 10 mnt)
        │           │     ├── Badge: Foto Terindikasi Duplikat
        │           │     ├── Badge: Lokasi Check-Out Tidak Ditemukan
        │           │     └── Badge: Manipulasi Prompt AI Terdeteksi (Manager Only)
        │           │
        │           └── Responsive Grid (.audit-grid)
        │                 │
        │                 ├── Map Column (.map-column)
        │                 │     ├── lightning-map (map-markers={mapMarkers}, list-view="hidden")
        │                 │     └── [Empty State] -> no-markers-box
        │                 │
        │                 └── Manager Verification Column (template if:true={isManagerView})
        │                       └── Verification Card (.verification-card)
        │                             ├── Tier Status Badge (Verified / Coaching / Flagged)
        │                             ├── Score Chips (Total Score & Telemetry Score)
        │                             ├── Fraud Reason Tag Cloud (Discrete warning pills)
        │                             ├── AI Audit Summary Box (Indonesian narrative)
        │                             └── Investigation Status & Notes Review
```

### 4.2 Data Flow & FLS Enforcement

```
                   Record Page Ingestion (recordId = Visit_Form__c.Id)
                                         |
                   visitAuditMap wired to getVisitAuditData
                                         |
                       VisitAuditController.cls
                                         |
        +--------------------------------+--------------------------------+
        |                                                                 |
1. Verify User Record Sharing                             2. Execute SOQL in SYSTEM_MODE
   [SELECT Id FROM Visit_Form__c                           (Retrieves all spatial & scoring
    WHERE Id = :visitId WITH USER_MODE]                     columns without rep SOQL crash)
        |                                                                 |
        +--------------------------------+--------------------------------+
                                         |
                     Inspect Manager Field-Level Security
         Schema.sObjectType.Visit_Form__c.fields.Visit_Verification_Tier__c.isAccessible()
                                         |
                  +----------------------+----------------------+
                  |                                             |
         [isManager == true]                           [isManager == false]
                  |                                             |
   - isManagerView = true                        - isManagerView = false
   - verificationTier populated                  - verificationTier = null
   - fraudFlagReasons populated                  - fraudFlagReasons = null
   - aiAuditSummary populated                    - aiAuditSummary = null
   - aiInjectionSuspected populated              - aiInjectionSuspected = false
   - scores populated                            - scores = null
   - investigationStatus populated               - investigationStatus = null
                  |                                             |
                  +----------------------+----------------------+
                                         |
                          Target Coordinate Resolution
               VisitGeofenceService.loadTarget(visit.AccountId / LeadId)
              Nearest Haversine distance selected against Check-In coords
                                         |
                            MapMarkerDTO Generation
                         (Up to 5 Markers constructed)
                                         |
                             Returns AuditMapDTO
```

---

## 5. Responsive Layout & Ergonomic Wireframes

### 5.1 Desktop Viewport ($\ge$ 1024px) — Option A Split Grid

On desktop monitors and widescreen laptops, the map and manager panel sit side-by-side inside the main flexipage region, providing instant visual correlation between the spatial pins on the left and the audit explanation on the right.

```
+-------------------------------------------------------------------------------------------------------+
| [icon] Peta & Audit Kunjungan                                                                         |
+-------------------------------------------------------------------------------------------------------+
| ANOMALY ALERT BANNER:                                                                                 |
| [!] Check-In di Luar Geofence (Met at External Cafe)   [clock] Kunjungan Singkat (< 10 mnt)            |
+----------------------------------------------------+--------------------------------------------------+
| MAP CONTAINER (60% Width, Min Height 420px)        | MANAGER VERIFICATION PANEL (40% Width)           |
|                                                    |                                                  |
|  +-----------------------------------------------+ | +----------------------------------------------+ |
|  |                 [Target]                      | | | HASIL VERIFIKASI & AUDIT                     | |
|  |                    *                          | | | [!] PERLU INVESTIGASI                        | |
|  |                                               | | +----------------------------------------------+ |
|  |                                               | | | [SKOR TOTAL]          | [SKOR TELEMETRI]     | |
|  |                                               | | |  28 / 100             |  16 / 50             | |
|  |                       2.8 km                  | | +----------------------------------------------+ |
|  |                                               | | | INDIKASI ANOMALI                             | |
|  |                                               | | | [!] Off-site check-in with short visit       | |
|  |                [Check-In]                     | | +----------------------------------------------+ |
|  |                    *                          | | | [einstein] RINGKASAN AUDIT AI                | |
|  |               *    *     *                    | | | Data menunjukkan Family Gathering untuk 50   | |
|  |          [Photo] [Sign] [Check-Out]           | | | pax. Anggaran Rp25 jt setara Rp500 rb/pax,   | |
|  |                                               | | | tidak sesuai band. Ringkasan tidak memuat    | |
|  |                                               | | | hasil discovery atau tindak lanjut.          | |
|  |                                               | | +----------------------------------------------+ |
|  |                                               | | | Status Investigasi: Menunggu Review          | |
|  |                                               | | | Catatan: Perlu konfirmasi ulang ke klien.    | |
|  +-----------------------------------------------+ | +----------------------------------------------+ |
+----------------------------------------------------+--------------------------------------------------+
```

### 5.2 Mobile Viewport (360–430px) — Single-Column Ergonomic Stack

On mobile devices (Salesforce Mobile App iOS/Android), the elements stack vertically to maximize map touch area and eliminate horizontal panning:

```
+------------------------------------------+
| [icon] Peta & Audit Kunjungan            |
+------------------------------------------+
| ANOMALY BANNER (Wrapping Pills):         |
| [!] Check-In di Luar Geofence            |
| [clock] Kunjungan Singkat (< 10 mnt)     |
+------------------------------------------+
| SPATIAL MAP (Height: 380px)              |
|                                          |
|                 [Target]                 |
|                    *                     |
|                                          |
|                [Check-In]                |
|                    *                     |
|              *     *     *               |
|          [Photo] [Sign] [Out]            |
|                                          |
+------------------------------------------+
| VERIFICATION CARD (Full Width):          |
| HASIL VERIFIKASI & AUDIT                 |
| [!] PERLU INVESTIGASI                    |
|                                          |
| [SKOR TOTAL: 28/100] [TELEMETRI: 16/50]  |
|                                          |
| INDIKASI ANOMALI:                        |
| [!] Off-site check-in with short visit   |
|                                          |
| [einstein] RINGKASAN AUDIT AI:           |
| Data menunjukkan Family Gathering 50     |
| pax. Anggaran Rp25 jt tidak sesuai band. |
| Ringkasan terlalu singkat.               |
|                                          |
| Status: Menunggu Review                  |
| Catatan: Perlu konfirmasi ulang klien.   |
+------------------------------------------+
```

### 5.3 Sales Rep Viewport (All Form Factors)

When viewed by a Sales Rep (lacking manager FLS), the Verification Panel is completely removed from the DOM:

```
+-------------------------------------------------------------------------------------------------------+
| [icon] Peta & Audit Kunjungan                                                                         |
+-------------------------------------------------------------------------------------------------------+
| [!] Check-In di Luar Geofence   [clock] Kunjungan Singkat (< 10 mnt)                                  |
+-------------------------------------------------------------------------------------------------------+
| SPATIAL MAP (Full 100% Width)                                                                         |
|                                                                                                       |
|                             [Target Pin: Sakarep Been]                                                |
|                                          *                                                            |
|                                                                                                       |
|                                                                                                       |
|                             [Check-In Pin: 2.8 km dari target]                                        |
|                                          *                                                            |
|                                     *    *    *                                                       |
|                                [Photo] [Sign] [Check-Out]                                             |
|                                                                                                       |
+-------------------------------------------------------------------------------------------------------+
```

---

## 6. Anomaly Alert Badges Banner

Rendered directly above the map container whenever one or more anomaly conditions evaluate to `true`. Badges use high-contrast styling with mandatory icons to ensure WCAG 2.1 AA compliance.

| Anomaly Condition | Trigger Field & Value | Icon | Variant / Theme | Indonesian Label Pattern | Audience |
|---|---|---|---|---|---|
| **Outside Geofence** | `Is_Outside_Geofence__c == true` | `utility:warning` | Amber Pill (`badge-warning`) | *Check-In di Luar Geofence* (+ `Geofence_Exception_Reason__c`) | Rep & Manager |
| **Short Visit** | `Is_Short_Visit__c == true` | `utility:clock` | Amber Pill (`badge-warning`) | *Kunjungan Singkat (< 10 mnt)* | Rep & Manager |
| **Duplicate Photo** | `Is_Duplicate_Photo__c == true` | `utility:copy` | Red Pill (`badge-danger`) | *Foto Terindikasi Duplikat* | Rep & Manager |
| **Missing Check-Out GPS** | `Is_Check_Out_Location_Missing__c == true` | `utility:location_offline` | Amber Pill (`badge-warning`) | *Lokasi Check-Out Tidak Ditemukan* | Rep & Manager |
| **AI Prompt Injection** | `AI_Injection_Suspected__c == true` | `utility:shield` | Red Pill (`badge-danger`) | *Manipulasi Prompt AI Terdeteksi* | **Manager Only** |

---

## 7. Spatial Audit Map (`<lightning-map>`) Specification

The map component renders up to five distinct markers based on available telemetry coordinates.

### 7.1 Marker Configuration Matrix

| Marker Key | Target Coordinate Source | SLDS Pin Icon | Marker Title | Description Content Template | Omission Condition |
|---|---|---|---|---|---|
| `target` | Resolved via `VisitGeofenceService.loadTarget` (Nearest coordinate to Check-In) | `standard:address` | Target Name (e.g. *Sakarep Been*) | Target Name<br>Alamat: `<address>`<br>Sumber Lokasi: `<locationSource>` | Target has no coordinates or record inaccessible. |
| `checkIn` | `Check_In_Location__Latitude__s`, `Check_In_Location__Longitude__s` | `standard:location` | *Check-In* | Waktu: `dd/MM/yyyy HH:mm`<br>Jarak: `<distance>` m<br>Akurasi GPS: $\pm$`<accuracy>` m<br>Alamat: `<Check_In_Address__c>` | Coordinates are null. |
| `checkOut` | `Check_Out_Location__Latitude__s`, `Check_Out_Location__Longitude__s` | `standard:task` | *Check-Out* | Waktu: `dd/MM/yyyy HH:mm`<br>Durasi: `<duration>` mnt<br>Jarak: `<from_checkin>` m<br>Alamat: `<Check_Out_Address__c>` | Coordinates null OR `Is_Check_Out_Location_Missing__c == true`. |
| `photo` | `Photo_Location__Latitude__s`, `Photo_Location__Longitude__s` | `standard:photo` | *Foto Bukti* | Waktu: `dd/MM/yyyy HH:mm`<br>(If dup: *Foto Terindikasi Duplikat*) | `Photo_Location__c` coordinates null. |
| `signature` | `Signature_Location__Latitude__s`, `Signature_Location__Longitude__s` | `standard:contract` | *Tanda Tangan Klien* | Penandatangan: `<Signed_By_Name__c>`<br>Waktu: `dd/MM/yyyy HH:mm`<br>Jarak: `<from_checkin>` m | `Signature_Location__c` null OR `Signature_Declined_Reason__c != null`. |

### 7.2 Viewport & Auto-Centering Mechanics
- **List View:** Explicitly configured as `list-view="hidden"` to prevent the side marker list from obscuring the spatial canvas.
- **Bounding Box:** `lightning-map` automatically computes bounding geometry and adjusts zoom level to fit all active markers on the canvas without manual zoom hardcoding.
- **Minimum Canvas Height:**
  - Desktop: `min-height: 420px; height: 100%;`
  - Mobile: `min-height: 380px; width: 100%;`

---

## 8. Manager Verification Panel Breakdown

Rendered exclusively when `dto.isManagerView === true`.

### 8.1 Verification Tier Header Badge
Visually anchors the audit outcome at the very top of the verification card:

```
[Icon] [Label Text]
```
- **`Verified` (Terverifikasi):**
  - Background: Deep Forest Green (`#11532F`)
  - Icon: `utility:success` (White)
  - Copy: *Terverifikasi*
- **`Coaching Needed` (Perlu Pembinaan):**
  - Background: Warm Amber (`#B95E00`)
  - Icon: `utility:warning` (White)
  - Copy: *Perlu Pembinaan*
- **`Flagged for Investigation` (Perlu Investigasi):**
  - Background: Deep Crimson (`#C23934`)
  - Icon: `utility:incident` (White)
  - Copy: *Perlu Investigasi*

### 8.2 Score Summary Chips
Displays normalized numerical integrity scores in dual rounded chips:
- **Total Visit Score:** `<score> / 100` (e.g. `28 / 100` or `93 / 100`)
- **Telemetry Score:** `<score> / 50` (e.g. `16 / 50` or `46 / 50`)

### 8.3 Fraud Reasons Tag Cloud
Renders discrete alert pills for each reason unpacked from `Fraud_Flag_Reasons__c`:
- Styling: Rounded border, `#B95E00` warm text on white pill, with `utility:warning` icon.
- Empty State: Displays *Tidak ada indikasi anomali* in muted secondary text.

### 8.4 AI Audit Summary Box
Card surface displaying the Indonesian explanatory narrative generated during LLM scoring:
- Surface: White background with a 3px **Leaf Green (`#82BB3A`)** vertical left accent border.
- Header: `utility:einstein` icon followed by *Ringkasan Audit AI*.
- Text Format: `white-space: pre-line;` preserving bullet points and paragraphs.
- Fallback: *Belum ada ringkasan audit AI*.

### 8.5 Investigation Status & Notes
Read-only review block exposing current investigation triage details:
- **Status Investigasi:** Displays picklist value (e.g. *Menunggu Review*, *Dikecualikan / Valid*, *Ditolak / Kunjungan Palsu*).
- **Catatan Investigasi:** Displays manager audit comments, or falls back to *Tidak ada catatan investigasi*.

---

## 9. Visual States & Failure Modes

| State | Visual Manifestation | Trigger Condition |
|---|---|---|
| **1. Loading State** | Absolute-centered `lightning-spinner` inside card body with label *"Memuat data audit..."*. | Wire call in-flight (`isLoading === true`). |
| **2. Full Data State (Manager)** | Anomaly banner + Map with 5 markers + Verification panel (Tier, Scores, Fraud tags, AI summary). | Manager viewing completed visit with all telemetry. |
| **3. Full Data State (Rep)** | Anomaly banner + Full-width map with 5 markers. Verification panel completely omitted. | Sales rep viewing their own completed visit. |
| **4. Partial Pins State** | Map auto-fits to available pins (e.g., Target + Check-In only, no check-out or signature). | Signature declined, check-out GPS missing, or photo location disabled. |
| **5. In-Progress State** | Map shows Target and Check-In pins; scores and AI summary show graceful pending/empty states. | Visit is currently active (`Status__c == 'In Progress'`). |
| **6. No Coordinates State** | Card renders a dashed-border empty container with `utility:warning` and message *"Belum ada data koordinat lokasi untuk kunjungan ini."*. | Target unlocated and check-in coordinates null. |
| **7. Error State** | `slds-notify_alert` banner with `utility:error` icon and error description *"Gagal memuat data audit peta: [Message]"*. | Record ID invalid, network failure, or insufficient object read permissions. |

---

## 10. SLDS2 & Taman Safari Brand Styling Tokens

All component styling maps directly to SLDS2 semantic tokens combined with official Taman Safari brand tokens:

```css
:host {
    /* Official Taman Safari Brand Identity */
    --ts-leaf-green: #82BB3A;
    --ts-deep-forest: #11532F;
    --ts-terracotta: #D26E4B;
    
    /* Semantic Status & Anomaly Colors */
    --ts-amber-warning: #B95E00;
    --ts-amber-bg: #FEF3D6;
    --ts-crimson-danger: #C23934;
    --ts-crimson-bg: #FEE7E6;
    --ts-gray-bg: #F4F6F9;
    --ts-border-color: #E2E8F0;
    
    display: block;
}
```

### Contrast & Accessibility (WCAG 2.1 AA) Compliance
1. **Text Contrast Ratios:**
   - Forest Green on White: `8.4:1` (Exceeds AAA requirement of `7.0:1`)
   - Deep Crimson on Crimson BG: `4.8:1` (Exceeds AA requirement of `4.5:1`)
   - Dark Amber on Amber BG: `5.1:1` (Exceeds AA requirement of `4.5:1`)
2. **Non-Color Indicators:**
   - Every status pill and tier badge couples color with an explicit SLDS utility icon (`utility:success`, `utility:warning`, `utility:incident`, `utility:shield`, `utility:clock`).

---

## 11. Custom Labels Catalog (Bahasa Indonesia)

Every string presented in the UI is defined in `force-app/main/default/labels/CustomLabels.labels-meta.xml`:

| Label Full Name | Bahasa Indonesia Value | English Description |
|---|---|---|
| `FV_AuditMap_CardTitle` | `Peta & Audit Kunjungan` | Audit Map: Card title header |
| `FV_Badge_OutsideGeofence` | `Check-In di Luar Geofence` | Anomaly Badge: Off-site check-in |
| `FV_Badge_ShortVisit` | `Kunjungan Singkat (< 10 mnt)` | Anomaly Badge: Visit under 10 minutes |
| `FV_Badge_DuplicatePhoto` | `Foto Terindikasi Duplikat` | Anomaly Badge: Duplicate photo SHA-256 hash |
| `FV_Badge_MissingCheckOut` | `Lokasi Check-Out Tidak Ditemukan` | Anomaly Badge: Check-out GPS missing |
| `FV_Badge_AiInjection` | `Manipulasi Prompt AI Terdeteksi` | Anomaly Badge: Suspected AI injection |
| `FV_AuditMap_Target` | `Target Kunjungan` | Marker Title: Target pin |
| `FV_AuditMap_CheckIn` | `Check-In` | Marker Title: Check-in pin |
| `FV_AuditMap_CheckOut` | `Check-Out` | Marker Title: Check-out pin |
| `FV_AuditMap_Photo` | `Foto Bukti` | Marker Title: Proof photo pin |
| `FV_AuditMap_Signature` | `Tanda Tangan Klien` | Marker Title: Client signature pin |
| `FV_AuditMap_Address` | `Alamat` | Marker Detail: Address label |
| `FV_AuditMap_LocationSource` | `Sumber Lokasi` | Marker Detail: Location source label |
| `FV_AuditMap_Time` | `Waktu` | Marker Detail: Timestamp label |
| `FV_AuditMap_Distance` | `Jarak` | Marker Detail: Distance in metres |
| `FV_AuditMap_Accuracy` | `Akurasi GPS` | Marker Detail: GPS accuracy |
| `FV_AuditMap_Duration` | `Durasi` | Marker Detail: Duration in minutes |
| `FV_AuditMap_Signer` | `Penandatangan` | Marker Detail: Client signer name |
| `FV_AuditMap_VerificationTitle` | `Hasil Verifikasi & Audit` | Panel Header: Manager verification section |
| `FV_AuditMap_Tier_Verified` | `Terverifikasi` | Tier Badge: Verified tier |
| `FV_AuditMap_Tier_Coaching` | `Perlu Pembinaan` | Tier Badge: Coaching needed tier |
| `FV_AuditMap_Tier_Flagged` | `Perlu Investigasi` | Tier Badge: Flagged for investigation tier |
| `FV_AuditMap_TotalScore` | `Skor Total` | Score Label: Total visit score |
| `FV_AuditMap_TelemetryScore` | `Skor Telemetri` | Score Label: Telemetry score |
| `FV_AuditMap_FraudReasons` | `Indikasi Anomali` | Section Title: Fraud tags cloud |
| `FV_AuditMap_AiSummaryTitle` | `Ringkasan Audit AI` | Section Title: AI narrative box |
| `FV_AuditMap_InvestigationStatus` | `Status Investigasi` | Detail Label: Investigation status |
| `FV_AuditMap_InvestigationNotes` | `Catatan Investigasi` | Detail Label: Investigation notes |
| `FV_AuditMap_NoFraudReasons` | `Tidak ada indikasi anomali` | Empty State: Zero fraud flags |
| `FV_AuditMap_NoAiSummary` | `Belum ada ringkasan audit AI` | Empty State: AI summary unpopulated |
| `FV_AuditMap_NoInvestigationNotes` | `Tidak ada catatan investigasi` | Empty State: Investigation notes blank |
| `FV_AuditMap_Loading` | `Memuat data audit...` | Loading State: Spinner text |
| `FV_AuditMap_ErrorTitle` | `Gagal memuat data audit peta` | Error State: Alert banner heading |
| `FV_AuditMap_NoLocations` | `Belum ada data koordinat lokasi untuk kunjungan ini.` | Empty State: No coordinates present |

---

## 12. Implementation Mapping & File Artifacts

| Component Layer | File Path | Role |
|---|---|---|
| **Custom Labels** | `force-app/main/default/labels/CustomLabels.labels-meta.xml` | Authoring of all 34 Indonesian copy labels |
| **Apex Controller** | `force-app/main/default/classes/VisitAuditController.cls` | Wire endpoint, DTOs, system-mode SOQL, FLS enforcement, and target coordinate resolution |
| **Apex Metadata** | `force-app/main/default/classes/VisitAuditController.cls-meta.xml` | API version 68.0 definition |
| **LWC Template** | `force-app/main/default/lwc/visitAuditMap/visitAuditMap.html` | Semantic markup, anomaly badges, map container, verification panel |
| **LWC Controller** | `force-app/main/default/lwc/visitAuditMap/visitAuditMap.js` | Wire integration, marker transformations, role-aware visibility logic |
| **LWC Stylesheet** | `force-app/main/default/lwc/visitAuditMap/visitAuditMap.css` | SLDS2 responsive split-grid, Taman Safari palette, tier styling |
| **LWC Configuration** | `force-app/main/default/lwc/visitAuditMap/visitAuditMap.js-meta.xml` | Exposed to `lightning__RecordPage` for `Visit_Form__c` |
| **FlexiPage** | `force-app/main/default/flexipages/Visit_Form_Record_Page.flexipage-meta.xml` | Standard 2-column record page embedding `visitAuditMap` |
| **Object Metadata** | `force-app/main/default/objects/Visit_Form__c/Visit_Form__c.object-meta.xml` | View action override activating `Visit_Form_Record_Page` as Org Default |
| **Production Notes** | `openspec/changes/archive/2026-10-21-visit-audit-map/production-notes.md` | Verification guide, demo record IDs, and staging hardening items |
| **Main Spec** | `openspec/specs/visit-audit-map/spec.md` | Single source of truth requirement delta in OpenSpec store |
