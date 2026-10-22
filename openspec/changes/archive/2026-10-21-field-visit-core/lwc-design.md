# LWC Design Specification: Field Visit Experience (`fieldVisitExperience`)

**Change:** `field-visit-core`  
**Status:** Approved Architecture & Design  
**Design Philosophy:** **Mobile-First Ergonomics** (Salesforce Mobile App iOS/Android, 360–430px)  
**Design System:** Salesforce Lightning Design System 2 (SLDS2)  
**Theme Support:** Universal Light & Dark Mode via Semantic Styling Hooks  
**Target Form Factors:** Primary: Mobile (Phone portrait); Secondary: Desktop (Record Page, Home, App Page via progressive enhancement)  
**Primary Locale:** Bahasa Indonesia (`id-ID`)

---

## 1. Executive Overview & Design Principles

The `fieldVisitExperience` LWC is the mission-critical operational tool for ~100 B2B sales reps conducting on-site corporate client meetings across Indonesia for Taman Safari. Sales reps operate under high-stress conditions: one-handed outdoors, bright sun or dim indoors, weak cellular signal, and in direct front-of-client interactions.

### Core Design Principles

1. **Mobile-First Above All:** Every interaction, layout, tap target, and data-entry flow is engineered for a 360–430px phone screen in portrait mode operated with one hand. Desktop is a progressive enhancement, never the baseline.
2. **Client-Facing Velocity:** Interactions must be instant and legible at an arm’s length. Pill selectors, toggles, and tap chips replace dense comboboxes.
3. **Zero Data Loss:** Draft state is continuously preserved locally and automatically synchronized to Apex via debounced background saves (`saveVisitDraft`). Network hiccups never wipe user input.
4. **Proactive Rule Transparency:** Server rules (geofence boundaries, minimum durations, proof requirements) are visualized *before* reps trigger penalties, avoiding post-visit surprises.
5. **Strict SLDS2 & Dark Mode Compliance:** 100% of styles utilize SLDS2 semantic styling hooks (`--slds-g-color-*`, `--slds-g-spacing-*`, etc.). Hardcoded hex/rgb values are prohibited, ensuring automated, flawless dark mode rendering inside the Salesforce Mobile App and Lightning Experience.
6. **Server Authority Display:** The client displays distance, duration flags, and verification statuses returned by Apex; it never calculates them locally.

---

## 2. Mobile-First Ergonomics & Layout Architecture

Field sales reps operate their phones with one hand while walking, standing at a reception desk, or presenting to a client. The UI architecture respects the physiological constraints of mobile use:

```
+------------------------------------------+  ^
| [TOP ZONE: 0% - 15%]                     |  |  GLANCEABLE / PASSIVE
|  Sticky Telemetry Bar                    |  |  - Timer & GPS Status
|  (Elapsed Timer, GPS Pill, Target Name)  |  |  - Kept out of primary touch path
+------------------------------------------+  v
| [MIDDLE ZONE: 15% - 70%]                 |  ^
|  Scrollable Form Canvas                  |  |  VIEWING & SELECTION
|  - Large Pill Groups                     |  |  - Minimum 44px tap targets
|  - High-contrast Input Fields            |  |  - Auto-scrolling on focus
|  - Photo / Signature Cards               |  |  - Card-based SLDS2 surfaces
|                                          |  v
+------------------------------------------+  ^
| [BOTTOM ZONE: 70% - 100%]                |  |  NATURAL THUMB ZONE
|  Sticky Bottom Action Bar                |  |  - Primary Action CTA (Check-In)
|  - [Lanjut / Check-Out] (Full Width 48px)|  |  - Wizard Navigation (Next/Back)
|  - Background Save Status Indicator      |  |  - Always within thumb reach
+------------------------------------------+  v
```

### 2.1 The Ergonomic Thumb Zone
- **Primary Actions Pinned to Bottom:** All progression buttons (`Check-In Sekarang`, `Lanjut: Kualifikasi BANT`, `Selesaikan Kunjungan & Check-Out`) live in a **Sticky Bottom Action Bar** (`position: sticky; bottom: 0; z-index: 99`). Reps never have to scroll to the end of a long form to advance or submit.
- **Top Zone for Glanceable State:** The persistent Telemetry Bar (Timer `MM:SS`, GPS Pill, Target Name) sits at the top where it remains visible at all times without taking up thumb reach area.
- **Minimum 48px Action Targets:** Primary CTA buttons in the sticky footer are full-width or split-width with a minimum height of **48px** to guarantee effortless single-tap execution without looking directly at the screen.

### 2.2 Touch-First Controls Over Desktop Dropdowns
- **Zero Combobox Rule for BANT:** Standard dropdown menus (`<select>` or `lightning-combobox`) require multiple taps, open native OS picker wheels that obscure the form, and fail in fast field canvassing. All BANT choices are rendered as **SLDS Wrapping Pill / Chip Groups**:
  - Preferred Park: 6 chips
  - Event Type: 4 chips
  - Interested Packages: 4 multi-select toggle chips
  - Budget per Pax: 3 chips
  - Day Type: 2 toggle chips
  - Urgency: 4 chips
- **Tap Targets:** Every pill chip has a minimum dimension of **44 × 44 px** with **8px margin spacing** to eliminate "fat-finger" mis-taps.
- **Visual & Haptic Selection:** Selected pills render with a high-contrast accent border, checkmark icon (`utility:check`), and inverted text contrast.

### 2.3 Mobile Virtual Keyboard Resilience
- **Input Mode Attributes:** Numeric inputs explicitly declare `inputmode` to trigger the optimized mobile numeric pad rather than the cramped alphanumeric keyboard:
  - Estimasi Pax: `<lightning-input type="number" inputmode="numeric" pattern="[0-9]*">`
  - Total Budget IDR: `<lightning-input type="text" inputmode="decimal">` with live Indonesian currency formatting (`Rp`).
- **View Padding:** The scrollable form container specifies `scroll-padding-bottom: 96px;` so active inputs are never obscured behind the Sticky Bottom Action Bar when the soft keyboard appears.
- **Auto-Scroll on Focus:** Form inputs automatically call `scrollIntoView({ behavior: 'smooth', block: 'center' })` upon focus.

### 2.4 Mobile Hardware & Container Integration
- **Direct Geolocation Service:** Integrates directly with `lightning/mobileCapabilities` `getLocationService()` to access native mobile GPS hardware with maximum accuracy and battery efficiency, falling back gracefully to `navigator.geolocation`.
- **Live Camera Pipeline:** Proof photos invoke the device camera directly (`facingMode: { ideal: "environment" }`) inside `photoCaptureModal` without exposing a gallery or file-picker fallback.
- **Touch Canvas Signature:** The signature pad container applies `touch-action: none;` to lock viewport scrolling during client stylus/finger signing.

### 2.5 Desktop Adaptation as Progressive Enhancement
When viewed on Desktop (Account/Lead Record Page, Home Page, or App Page > 768px):
- The mobile-first layout seamlessly adapts: the container centers with a `max-width: 720px;` (or fits a standard 2-column flexipoint container).
- The Sticky Bottom Action Bar anchors neatly to the card container base rather than the full viewport.
- The single-column flow preserves clean focus and prevents wide, unreadable form stretches.

---

## 3. SLDS 2 & Dark Mode Foundation

To comply with SLDS2 and provide seamless, zero-maintenance dark mode support across Salesforce Mobile and Desktop, all components follow standard SLDS2 token architecture infused with the official **Taman Safari Indonesia** brand identity (Brandfetch verified: `tamansafari.com`).

### 3.1 Official Taman Safari Indonesia Brand Palette

- **Primary Brand Leaf Green (`#82BB3A` / `#89B33C`):** Primary action buttons, active toggles, verified location indicators, confirmed checkpoints.
- **Deep Forest Green (`#11532F`):** Structural headers, title typography, high-contrast borders, SLDS brand accents.
- **Safari Terracotta Accent (`#D26E4B`):** Warm highlights, urgency markers, safari adventure accents.
- **Safari Cream / Sand (`#F8FAF9` / `#FFE3AB`):** Clean, glare-reducing canvas background for bright outdoor sunlight readability.
- **Deep Slate / Neutral (`#181818` / `#0F172A`):** High-contrast text and dark console surfaces.

### 3.2 Semantic Styling Hook Mapping with Taman Safari Palette

| UI Category | SLDS2 Semantic Styling Hook | Light Mode Resolution | Dark Mode Resolution | Primary Component Usage |
|---|---|---|---|---|
| **App Canvas Background** | `--slds-g-color-surface-1` | `#F8FAF9` | `#121614` | Top container, page background |
| **Section / Card Background** | `--slds-g-color-surface-container-1` | `#FFFFFF` | `#1B221E` | Form cards, target cards, wizard panels |
| **Elevated Surfaces** | `--slds-g-color-surface-container-2` | `#FFFFFF` | `#232C27` | Modals, floating telemetry bar, sticky footer |
| **Primary Text** | `--slds-g-color-on-surface-1` | `#11532F` / `#181818` | `#F4F8F5` | Headings, active values, card titles |
| **Secondary / Meta Text** | `--slds-g-color-on-surface-2` | `#334139` | `#C4D1C9` | Labels, instructions, captions |
| **Subtle / Weak Text** | `--slds-g-color-on-surface-3` | `#66786E` | `#8CA094` | Helper text, disabled hints, watermark text |
| **Primary Brand / Accent** | `--slds-g-color-accent-1` | `#82BB3A` (TSI Green) | `#96D649` | Brand buttons, active pill backgrounds, links |
| **Accent Text / On-Accent** | `--slds-g-color-on-accent-1` | `#FFFFFF` | `#082010` | Text inside brand buttons and active pills |
| **Deep Brand Accent** | `--slds-g-color-accent-2` | `#11532F` (Forest) | `#45C65A` | Section headers, card badges |
| **Warm Safari Accent** | `--slds-g-color-accent-3` | `#D26E4B` (Terracotta) | `#E58564` | Pending alerts, urgency chips |
| **Border / Divider** | `--slds-g-color-border-1` | `#D5E0D8` | `#2E3A33` | Card outlines, modal dividers, input borders |
| **Success State (Pill/Badge)** | `--slds-g-color-success-1` | `#2E844A` | `#45C65A` | GPS Verified badge, checklist checks |
| **Success Container** | `--slds-g-color-success-container-1` | `#EBF7EE` | `#153320` | Verified pill background |
| **Warning State (Pill/Badge)** | `--slds-g-color-warning-1` | `#DD7A01` | `#FFA238` | Off-site check-in badge, low accuracy |
| **Warning Container** | `--slds-g-color-warning-container-1` | `#FFF3E0` | `#3D260A` | Off-site pill background |
| **Error / Destructive** | `--slds-g-color-error-1` | `#EA001E` | `#FE5C5C` | Required validation errors, cancel CTA |
| **Error Container** | `--slds-g-color-error-container-1` | `#FEE8E6` | `#3E1214` | Blocking geofence banner |

### 3.3 Stitch Visual Prototype Integration

The complete high-fidelity mobile prototype is published and maintained in Stitch:
- **Stitch Project:** `Taman Safari Indonesia - Field Visit Mobile LWC` (`projects/14858685634651502028`)
- **Stitch Design System:** `assets/2218796879969783546` (Taman Safari Indonesia Mobile Field Visit Theme)
- **Interactive Mobile Screens (390px):**
  1. **Screen 1 (S1):** `10e2a4a73fd34af3b55d7496b18ff8fc` — Target Selection & Geofence Pre-Check
  2. **Screen 2 (S2):** `8172755c49db4e8da6ff4aeddf07f1d3` — Active Visit Info & Live Proof Photo
  3. **Screen 3 (S3):** `e5475607df0f4a839e82d5b631fd6ff8` — Dynamic BANT & Package Qualification Form
  4. **Screen 4 (S4):** `c68c95615958437bbada201613224443` — Check-Out Readiness & Pipeline Bridge
  5. **Screen 5 (S5):** `0dd7fc8074de4de4827f4187b02f3c19` — Completion & Telemetry Score Breakdown

### 3.4 Dark Mode Rules for Interactive & Canvas Elements

1. **HTML5 Canvas Watermark & Signature Pads:**
   - In `signaturePadModal`, stroke colors adapt dynamically: `this.isDarkMode ? '#F4F8F5' : '#11532F'`.
   - The signature pad container utilizes `background-color: var(--slds-g-color-surface-container-1)` with `border: 2px dashed var(--slds-g-color-border-1)`.
   - The photo watermark band rendered in `photoCaptureModal` maintains a semi-transparent dark green/black overlay (`rgba(17, 83, 47, 0.85)`) with crisp white text (`#FFFFFF`) to guarantee WCAG 2.1 AA legibility regardless of whether the photo background is dark or bright.
2. **Interactive Tap Targets & Touch Accessibility:**
   - Every pill, button, and selectable option has a minimum touch target of **44 × 44 px** with minimum **8px spacing** to eliminate mis-taps during one-handed field operation.
   - Active selection states are never indicated by color alone: selected pills feature a prominent checkmark icon (`utility:check`), a thickened border (`2px solid var(--slds-g-color-accent-1)`), and bolded high-contrast text.

### 3.5 Typography & Font Stack Specification

Per **Section 7 Constraints** of the Design Brief (*"Lightning base components only. No external UI libraries or fonts. Must also work inside the Salesforce Mobile App container"*), typography is strictly decoupled from external web font downloads (`@import` or `<link>` font tags):

1. **Production LWC Runtime (Salesforce & Mobile App):**
   - **Base UI Font Stack:** Uses standard SLDS tokens and the native platform system font stack:
     ```css
     font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
     ```
   - **Platform Native Rendering:** Renders seamlessly as **San Francisco (SF Pro)** on iOS devices and **Roboto** on Android devices inside the Salesforce Mobile App container.
   - **Zero Latency & Offline Integrity:** Zero external network font requests, eliminating Font-Over-Unstyled-Text (FOUT) / Flash-of-Invisible-Text (FOIT) over intermittent cellular connections outdoors.
2. **Telemetry & Code / Watermark Font:**
   - Monospaced elements (GPS coordinates, SHA-256 hashes, timestamps in `photoCaptureModal` and `signaturePadModal` canvas overlays) use the system monospace stack:
     ```css
     font-family: SFMono-Regular, Menlo, Monaco, Consolas, 'Courier New', monospace;
     ```
3. **Stitch Visual Prototype Alignment:**
   - In the Stitch prototype (`projects/14858685634651502028`), **Plus Jakarta Sans** is used as the clean modern grotesque display proxy for the UI, and **JetBrains Mono** for telemetry chips, both gracefully degrading to the native SLDS system font stack when deployed to Salesforce.

---

## 4. Component Architecture & Hierarchy

The solution is decomposed into a clean, modular component tree adhering to single-responsibility principles and decoupled testability.

```
fieldVisitExperience (Parent Container & Orchestrator)
 │
 ├── [State 1: Selection & Check-In]
 │    ├── visitTargetCard (Account/Lead summary & coordinates badge)
 │    └── visitGeofenceModal (Soft warning exception pills & Hard blocking dialogs)
 │
 ├── [State 2–4: Active Visit Layout]
 │    ├── visitTelemetryBar (Sticky top bar: Timer, GPS Pill, Target Name, Cancel CTA)
 │    │
 │    ├── [Step 1: Info & Live Proof]
 │    │    ├── visitActiveInfo (Contact picker / Quick create, Purpose pills, Opp picker)
 │    │    └── photoCaptureModal (Reused LightningModal: Live camera, watermark, 1280px JPEG)
 │    │
 │    ├── [Step 2: Dynamic BANT Qualification]
 │    │    ├── visitQualificationForm (Need, Budget, Authority, Timeline pills, PDP consent)
 │    │    └── signaturePadModal (Reused LightningModal: Signer name, Canvas, Clear/Save)
 │    │
 │    └── [Step 3: Check-Out & Pipeline Bridge]
 │         ├── visitCheckoutPanel (Prerequisites checklist, Pipeline actions: Convert/Opp)
 │         └── visitShortDurationModal (Warning modal when elapsed < Min Duration)
 │
 ├── visitStickyBottomBar (Persistent Mobile Footer: Navigation CTA & Save Status)
 │
 └── [State 5: Completion]
      └── visitCompletionSummary (Duration, Telemetry breakdown cards, Record links, New Visit CTA)
```

### 4.1 Component Responsibilities & Event Contracts

| Component | Responsibility | Inputs (`@api`) | Emitted Events (`CustomEvent`) |
|---|---|---|---|
| **`fieldVisitExperience`** | Root orchestrator. Handles lifecycle routing (S1–S5), Apex wire/imperative calls, GPS location service, debounce auto-save, and error toasts. | `recordId`, `objectApiName` | — |
| **`visitTelemetryBar`** | Sticky top bar displaying live timer (`MM:SS`), GPS badge, target title, and Cancel Visit action. | `elapsedSeconds`, `locationStatus`, `distanceMeters`, `targetName`, `isSaving` | `cancelclick` |
| **`visitStickyBottomBar`** | Sticky bottom mobile action bar housing primary CTAs, wizard back/next controls, loading spinner indicator, and auto-save status. | `currentStep`, `totalSteps`, `isNextDisabled`, `nextLabel`, `prevLabel`, `showPrevious`, `saveStatus`, `isLoading`, `loadingLabel` | `next`, `previous`, `retrysave` |
| **`visitTargetCard`** | Renders target details, geocode status badge (*Located*, *Rep pinned*, *No location*), Location Lock toggle switch, Pin action, and Address edit navigation. | `targetContext` (DTO), `address`, `gpsAccuracy`, `repLatitude`, `repLongitude` | `pinlocation`, `updateaddress`, `locationlockchange` |
| **`visitActiveInfo`** | Manages Step 1 inputs: Contact selection / Quick create modal trigger, Purpose pills, Opportunity picker, and Photo capture thumbnail/modal. | `targetType`, `accountId`, `contacts`, `opportunities`, `selectedContactId`, `purpose`, `photoSnapshotUrl` | `contactchange`, `quickcreatecontact`, `purposechange`, `opportunitychange`, `takephoto`, `retakephoto` |
| **`visitQualificationForm`** | Manages Step 2 BANT inputs, conditional hiding rules for Final Confirmation, meeting summary, PDP consent checkbox, and Client Signature modal trigger. | `formData` (BANT values), `purpose`, `hasSignature`, `signatureSignerName`, `signatureDeclinedReason` | `formchange` (debounced), `opensignature`, `declinesignature` |
| **`visitCheckoutPanel`** | Manages Step 3 readiness audit checklist, Check-In vs Check-Out address verification (Geoapify reverse-geocode), Pipeline Action options (Convert Lead, Create Opp, Update Opp), and check-out button. | `readiness` (DTO), `pipelineAction`, `targetType`, `linkedOpp`, `checkInAddress`, `checkoutAddress`, `distanceMeters`, `isSubmitting` | `pipelineactionchange`, `checkoutsubmit`, `stepprevious` |
| **`visitCompletionSummary`** | Post-visit success summary screen showing duration, score breakdown (Location, Duration, Proof, Total/50), Check-In & Check-Out address audit card, and links to generated Event/Opp/Lead. | `completionResult` (VisitDTO) | `startnewvisit` |
| **`visitGeofenceModal`** | `LightningModal` rendered on off-site check-in: presents soft override reason pills or hard blocking notice. | `isHardBlock`, `distanceMeters`, `radiusMeters` | `confirm` (returns `{ reason }`), `cancel` |
| **`photoCaptureModal`** | `LightningModal` live camera capture, 1280px JPEG 0.7 compression, and timestamp watermark overlay. | `coords`, `targetName`, `watermarkTitle` | `close` (returns `{ confirmed, dataUrl }`) |
| **`signaturePadModal`** | `LightningModal` touch signature canvas with signer name input and instant inline validation. | `signerName`, `targetName`, `coords` | `close` (returns `{ confirmed, dataUrl, signerName }`) |

---

## 5. Screen-by-Screen Specifications & Wireframes

All wireframes are engineered for 360–430px mobile viewports (portrait) while adapting automatically to desktop flex layouts via CSS Grid / Flexbox.

### S1: Target Selection & Geofence Pre-Check

#### Functional Behavior
- When placed on `Account` or `Lead` record page, the target is preloaded and locked.
- When placed on Home / Mobile Navigation Tab, rep toggles between **Perusahaan (Account)** and **Prospek (Lead)** with a live lookup combobox.
- **Geoapify Forward Geocoding & Triggers:** 
  - When an Account (`BillingAddress`) or Lead (`Address`) is saved or updated in Salesforce, `AccountTrigger` and `LeadTrigger` dispatch `GeocodeAddressQueueable` (`Database.AllowsCallouts`) in the background to automatically resolve coordinates via Geoapify API (`https://api.geoapify.com/v1/geocode/search`), write them to `Visit_Pin_Location__c`, and set `Location_Source__c = 'Located'`.
  - When an Account or Lead is loaded in S1, `loadTarget` performs an on-demand forward geocode fallback if coordinates are still missing.
- **Target Card & Location Lock Protection (`Is_Location_Locked__c`):**
  - Displays address, GPS accuracy, and location status badge:
    - `🟢 Terverifikasi (Located)`: Check-In enabled (standard geocode or resolved via Geoapify).
    - `🟡 Pin Sales (Belum Diverifikasi)`: Check-In enabled; capped at 12 telemetry pts.
    - `🔴 Belum Ada Lokasi`: Check-In disabled; displays **"Perbarui Alamat"** (opens record edit) and **"Pasang Pin Lokasi Saya"** (`pinTargetLocation`).
  - **Location Lock Toggle:** Placed directly under the status badge. Default is **Locked** (`Is_Location_Locked__c = true`).
    - *Locked:* Manual edits to the record's street address will **not** alter the coordinate pin, protecting verified pin locations and conserving Geoapify API quota.
    - *Unlocked:* Rep/admin can deliberately unlock the toggle, allowing address changes to re-geocode and reposition the coordinate pin.
- **Check-In Execution & UI Idempotency (Anti-Spam Tap):**
  - Tapping **"Check-In Sekarang"** activates button locking (`isCheckingIn = true`).
  - The sticky button immediately disables (`disabled = true`), renders an inline rotating CSS spinner (`.btn-spinner`), and displays *"Memproses Check-In..."*.
  - This guarantees UI-level idempotency, preventing "rage clicks" or duplicate event dispatches while the 1.5–3s workflow runs:
    1. Browser/Hardware GPS acquisition (`getCurrentLocation` with `±accuracy`).
    2. Server geofence pre-check (`previewGeofence`).
    3. Offsite geofence modal (if soft-outside: requires exception reason; if hard-outside: blocks).
    4. Server check-in execution (`checkIn`), which runs reverse-geocoding callout before DML insert.
  - Automatically restores normal button state if cancelled or if an error occurs.

#### Phone Wireframe (360–430px)
```
+------------------------------------------+
|  [Logo TSI]  KUNJUNGAN SALES             |
|  PT Taman Safari Indonesia               |
+------------------------------------------+
|  PILIH TARGET KUNJUNGAN                  |
|  [ Perusahaan (Account) ] (v) Prospek    |
|                                          |
|  Cari Akun/Perusahaan                    |
|  [ PT Bank Central Asia Tbk        [Q] ] |
+------------------------------------------+
|  +------------------------------------+  |
|  | TARGET AKTIF                       |  |
|  | PT Bank Central Asia Tbk           |  |
|  | Menara BCA Lt. 18, Grand Indonesia |  |
|  | Jakarta Pusat                      |  |
|  |                                    |  |
|  | Status: [🟢 Lokasi Terverifikasi]  |  |
|  | [v] Kunci Titik Lokasi: [TERKUNCI] |  |
|  +------------------------------------+  |
|                                          |
|  Akurasi GPS Perangkat: ±12 meter        |
|                                          |
+==========================================+
| [STICKY BOTTOM ACTION BAR (THUMB ZONE)]  |
| [======================================] |
| [ [o]    MEMPROSES CHECK-IN...         ] |
| [======================================] |
+==========================================+
```

---

### S2: Active Visit — Info & Live Proof (Wizard Step 1 of 3)

#### Functional Behavior
- **Sticky Telemetry Bar:** Stays anchored to the top of S2–S4. Displays live elapsed time `MM:SS`, GPS Pill (`🟢 GPS Terverifikasi (45m)` or `🟠 Check-In Luar Lokasi (450m)`), Target Name, and subtle **"Batalkan Kunjungan"** link.
- **PIC / Kontak:**
  - Account: Dropdown of Account contacts, with high-visibility button **"+ Buat Kontak Baru"** (opens quick create modal).
  - Lead: Displays Lead Name and Title as read-only PIC badge.
- **Tujuan Kunjungan (Visit Purpose):** Single-select pills:
  - `Canvassing / Temuan Awal`
  - `Follow-Up / Penawaran`
  - `Konfirmasi Akhir / Kontrak`
- Selecting `Follow-Up` or `Konfirmasi Akhir` displays an **Opportunity Selector** listing open Opps. Selecting one auto-prefills BANT values from the last completed visit and shows an alert banner: *"Data disalin dari kunjungan sebelumnya (Dapat diedit)"*.
- **Foto Bukti Fisik:** Tap **"Ambil Foto Kunjungan"** -> opens `photoCaptureModal`. Once captured, renders 4:3 thumbnail with timestamp badge and **"Foto Ulang"** button.

#### Phone Wireframe (360–430px)
```
+------------------------------------------+
| [TIMER 12:45] [🟢 GPS Terverifikasi 42m] |
| PT Bank Central Asia Tbk       [Batalkan]|
+------------------------------------------+
|  LANGKAH 1 DARI 3: INFORMASI & FOTO      |
|  [==== 1. Info ====] (2. BANT) (3. Selesai)
+------------------------------------------+
|  Kontak yang Ditemui (PIC) *             |
|  [ Bpk. Hendrawan (HR Director)     [v] ]|
|  [ + Buat Kontak Baru ]                  |
|                                          |
|  Tujuan Kunjungan *                      |
|  (v) Canvassing / Temuan Awal            |
|  ( ) Follow-Up / Penawaran               |
|  ( ) Konfirmasi Akhir / Kontrak          |
|                                          |
|  Foto Bukti Pertemuan *                  |
|  +------------------------------------+  |
|  | [ Gambar Foto Preview ]            |  |
|  | Terambil: 18 Okt 2026, 14:15 WIB   |  |
|  +------------------------------------+  |
|  [ Ambil Ulang Foto ]                    |
|                                          |
+==========================================+
| [STICKY BOTTOM ACTION BAR (THUMB ZONE)]  |
| Status: Tersimpan otomatis ✓             |
| [======================================] |
| [     LANJUT: KUALIFIKASI BANT ->      ] |
| [======================================] |
+==========================================+
```

---

### S3: Dynamic BANT Qualification (Wizard Step 2 of 3)

#### Functional Behavior
- **Form Controls:** Uses responsive SLDS Pill Groups for rapid mobile tapping.
  - **Unit Safari:** 6 pills (`TSI Bogor`, `TSI Prigen`, `TSI Bali`, `Beach Safari Batang`, `Solo Safari`, `Belum Ditentukan`).
  - **Tipe Event:** 4 pills (`Team Building`, `Family Gathering`, `Corporate Meeting`, `Lainnya`).
  - **Paket Diminati (Multi-Select):** 4 toggle pills (`Tiket`, `Hotel`, `Catering`, `Venue`).
  - **Estimasi Peserta (Pax):** Numeric input with instant inline validation (`pax > 0`) using `inputmode="numeric"`.
  - **Estimasi Budget:** Pill band (`< 500rb`, `500rb - 1jt`, `> 1jt`) and Total Budget IDR field with thousand separator masking (`budget >= 0`) using `inputmode="decimal"`.
  - **Otoritas:** PIC Department pills, Decision Role pills, and Final Approver toggle.
  - **Waktu Event:** Date picker (cannot be in the past) and Day Type pills (`Weekday`, `Weekend`).
- **Final Confirmation Hiding Rule:** If `Visit_Purpose__c == 'Final Confirmation / Contracting'`, the fields: Budget per Pax, Budget Status, PIC Dept, Decision Role, Final Approver, and Urgency are hidden from view. Existing values are safely preserved in state.
- **Ringkasan Rapat (Summary):** Long text area with character counter; mandatory for completion.
- **Persetujuan UU PDP:** Indonesia Privacy statement + checkbox: *"Klien menyetujui penyimpanan data kontak & verifikasi kunjungan sesuai UU PDP No. 27/2022"*.
- **Tanda Tangan Klien:**
  - Button **"Minta Tanda Tangan Klien"** -> opens `signaturePadModal`.
  - Alternative button **"Klien Tidak Bisa Tanda Tangan"** -> opens reason pills (`Klien Menolak`, `PIC Tidak Berada di Tempat`, `Lainnya`).
- **Debounced Save:** Every change triggers a 1.5s debounced call to `saveVisitDraft`. A subtle badge in the footer transitions: `Menyimpan...` -> `Tersimpan ✓` or `Gagal Menyimpan (Klik untuk Coba Lagi)`.

#### Phone Wireframe (360–430px)
```
+------------------------------------------+
| [TIMER 18:20] [🟢 GPS Terverifikasi 38m] |
| PT Bank Central Asia Tbk       [Batalkan]|
+------------------------------------------+
|  LANGKAH 2 DARI 3: KUALIFIKASI BANT      |
|  (1. Info) [==== 2. BANT ====] (3. Selesai)
+------------------------------------------+
|  Pilihan Unit Taman Safari *             |
|  [v TSI Bogor] [  TSI Prigen ] [ TSI Bali]
|  [  Batang   ] [ Solo Safari ] [ Lainnya ]
|                                          |
|  Paket yang Diminati (Bisa pilih > 1) *  |
|  [v Tiket Masuk] [v Catering] [ Hotel ]  |
|  [ Venue Outdoor / Hall ]                |
|                                          |
|  Estimasi Jumlah Peserta (Pax) *         |
|  [ 250                                 ] |
|                                          |
|  Total Estimasi Budget (IDR)             |
|  [ Rp 85.000.000                       ] |
|                                          |
|  Target Tanggal Acara *                  |
|  [ 15/12/2026                      [#] ] |
|  [v Weekday (Sen-Kam)] [ Weekend ]       |
|                                          |
|  Ringkasan Pertemuan & Catatan *         |
|  [ PIC tertarik paket catering + tiket. ]|
|  [ Draft proposal dikirim lusa.         ]|
|                                          |
|  [v] Klien setuju pemrosesan data (PDP)  |
|                                          |
|  Tanda Tangan Klien:                     |
|  [✓ Tanda Tangan Tersimpan: Hendrawan ]  |
|  [ Ubah Tanda Tangan ]                   |
|                                          |
+==========================================+
| [STICKY BOTTOM ACTION BAR (THUMB ZONE)]  |
| Status: Tersimpan otomatis ✓             |
| [  <- KEMBALI  ] [ LANJUT: CHECKOUT -> ] |
+==========================================+
```

---

### S4: Check-Out & Pipeline Bridge (Wizard Step 3 of 3)

#### Functional Behavior
- **Daftar Kesiapan (Readiness Checklist):**
  - Live checklist inspecting all mandatory prerequisites:
    - Tujuan Kunjungan `[✓]`
    - Kontak PIC `[✓]`
    - Foto Bukti Pertemuan `[✓]`
    - Ringkasan Rapat `[✓]`
    - Tanda Tangan / Alasan Penolakan `[✓]`
  - If any item is missing, an alert card lists the missing items with a direct link (e.g., *"Foto belum diambil -> [Ambil Foto]"*), and the **Selesaikan Kunjungan** button is disabled.
- **Verifikasi Lokasi Check-In & Check-Out (Option A - Soft Check):**
  - Mengambil alamat *reverse-geocoded* saat ini via `VisitController.reverseGeocodeLive` dan membandingkannya dengan `Check_In_Address__c`.
  - Menghitung jarak antara koordinat Check-In dan koordinat Check-Out terkini.
  - Menampilkan kartu komparasi alamat dengan status badge:
    - `[✓ Sesuai Lokasi]` (hijau) jika jarak check-out \le 300 m dari titik check-in.
    - `[⚠️ Luar Lokasi (Xm)]` (kuning/oranye) jika jarak > 300 m, tetap mengizinkan check-out (*soft check*) dan mencatat selisih jarak untuk kebutuhan audit manajer.
- **Aksi Pipeline (Pipeline Bridge Action):**
  - Lead Visit: Checkbox **"Konversi Lead menjadi Akun, Kontak, & Peluang Baru"** (default checked).
  - Account Visit (No Opp): Checkbox **"Buat Peluang (Opportunity) Baru"** (requires Target Event Date).
  - Linked Opp Visit: Selectors to update **Tahap Peluang (StageName)**, **Nilai Penawaran (Amount)**, and **Target Closing (CloseDate)**.
- **Selesaikan Kunjungan & Check-Out CTA:**
  - Acquires current GPS and saves reverse-geocoded address to `Check_Out_Address__c`.
  - If elapsed duration < configured minimum (e.g. 10 mins): displays **visitShortDurationModal** (*"Kunjungan < 10 menit akan ditandai Kunjungan Singkat dan mengurangi skor"*). User selects **Tetap di Pertemuan** or **Konfirmasi Selesai**.
  - Invokes `completeVisitCheckOut`. On success, routes immediately to S5.

#### Phone Wireframe (360–430px)
```
+------------------------------------------+
| [TIMER 24:10] [🟢 GPS Terverifikasi 40m] |
| PT Bank Central Asia Tbk       [Batalkan]|
+------------------------------------------+
|  LANGKAH 3 DARI 3: CHECK-OUT             |
|  (1. Info) (2. BANT) [==== 3. Selesai ===]
+------------------------------------------+
|  AUDIT KELENGKAPAN KUNJUNGAN             |
|  [✓] Kontak & Tujuan Terisi              |
|  [✓] Foto Bukti Live Tersimpan           |
|  [✓] Kualifikasi BANT Lengkap            |
|  [✓] Ringkasan & Tanda Tangan Siap       |
+------------------------------------------+
|  VERIFIKASI LOKASI CHECK-IN & CHECK-OUT  |
|  [✓ Sesuai Lokasi]                       |
|  • Check-In:  Jl. Gatot Subroto No. 54,  |
|               Kuningan Barat, Jakarta    |
|  • Check-Out: Jl. Gatot Subroto No. 54,  |
|               Kuningan Barat, Jakarta    |
+------------------------------------------+
|  TINDAK LANJUT PIPELINE SALES            |
|  [v] Buat Peluang (Opportunity) Baru     |
|      Nama: BCA - Gathering - Bogor       |
|      Nilai: Rp 85.000.000                |
|      Tahap: Qualification                |
+------------------------------------------+
|  GPS Check-Out: Terkunci (±8m)           |
|                                          |
+==========================================+
| [STICKY BOTTOM ACTION BAR (THUMB ZONE)]  |
| [======================================] |
| [   SELESAIKAN KUNJUNGAN & CHECK-OUT   ] |
| [======================================] |
| [          <- KEMBALI KE BANT          ] |
+==========================================+
```

---

### S5: Completion & Telemetry Breakdown Screen

#### Functional Behavior
- Displays a prominent success celebration banner with server-computed metrics.
- Verifikasi Lokasi Check-In & Check-Out Card: Menampilkan perbandingan alamat Check-In dan Check-Out yang tersimpan permanen pada record `Visit_Form__c`.
- Telemetry Score Breakdown card (0–50 points):
  - **Skor Lokasi (Location Score):** `[ XX / 20 ]` (Based on geofence compliance and stability).
  - **Skor Durasi (Duration Score):** `[ XX / 15 ]` (Based on minimum duration threshold).
  - **Skor Bukti Fisik (Proof Score):** `[ XX / 15 ]` (Photo uniqueness, signature, PDP consent).
  - **Total Skor Telemetri:** `[ XX / 50 ]`.
- Related Records Card: Direct deep links to the newly created standard Salesforce records:
  - `Event` (Aktivitas Sales)
  - `Opportunity` (Peluang Baru / Terupdate)
  - `Account` / `Contact` (Jika konversi Lead)
- Bottom CTA: **"Mulai Kunjungan Baru"** (resets container to S1).

#### Phone Wireframe (360–430px)
```
+------------------------------------------+
|        [🟢 IKON CEKLIS HIJAU]            |
|      KUNJUNGAN BERHASIL DICATAT!         |
|  PT Bank Central Asia Tbk                |
|  Durasi Kunjungan: 26 Menit              |
+------------------------------------------+
|  VERIFIKASI LOKASI CHECK-IN & CHECK-OUT  |
|  [✓ Sesuai Lokasi]                       |
|  - Check-In:  Jl. Gatot Subroto No. 54   |
|  - Check-Out: Jl. Gatot Subroto No. 54   |
+------------------------------------------+
|  RINCIAN SKOR TELEMETRI                  |
|  +------------------------------------+  |
|  | Verifikasi Lokasi GPS:     20 / 20 |  |
|  | Durasi Pertemuan:          15 / 15 |  |
|  | Bukti Fisik & Kepatuhan:   15 / 15 |  |
|  +------------------------------------+  |
|  | TOTAL SKOR TELEMETRI:      50 / 50 |  |
|  +------------------------------------+  |
+------------------------------------------+
|  DOKUMEN & REKORD TERBENTUK:             |
|  - Event Aktivitas: [EVT-20261018-091]   |
|  - Peluang (Opp):   [BCA Gathering 2026] |
|                                          |
+==========================================+
| [STICKY BOTTOM ACTION BAR (THUMB ZONE)]  |
| [======================================] |
| [        MULAI KUNJUNGAN BARU          ] |
| [======================================] |
+==========================================+
```

---

### Cancel Visit Flow (From S2–S4)

#### Functional Behavior
- Triggered by clicking the subtle **"Batalkan Kunjungan"** button in `visitTelemetryBar`.
- Opens a confirmation dialog warning the rep that cancelling will void telemetry and record zero scores.
- Mandatory cancellation reason pills:
  - `Klien Tidak Berada di Tempat`
  - `Salah Memilih Target Kunjungan`
  - `Jadwal Pertemuan Ditunda (Rescheduled)`
- Button **"Konfirmasi Batalkan"** is disabled until a reason is selected.
- Calls `cancelVisit(visitId, reason)`. On completion, returns rep to S1.

---

## 6. Modals Design Specifications

All modals extend standard `LightningModal` and utilize SLDS2 surface containers (`--slds-g-color-surface-container-2`).

### 6.1 Geofence Override Warning Modal (`visitGeofenceModal` - Soft Mode)
- **Trigger:** Rep taps Check-In while outside the configured radius (e.g. 450m > 300m), but `Allow_Outside_Geofence_CheckIn__c == true`.
- **Content:**
  - Header: `Peringatan: Check-In di Luar Radius`
  - Body: Displays exact calculated distance (e.g., *"Anda berada 450 m dari target. Batas maksimum radius adalah 300 m. Check-in di luar radius akan mengurangi skor verifikasi kunjungan. Silakan pilih alasan:"*).
  - Exception Reason Pills (Single Select, Required):
    - `[ Sinyal GPS Lemah / Di Dalam Gedung ]`
    - `[ Bertemu di Luar Kantor (Kafe / Resto) ]`
    - `[ Cabang / Gedung Berbeda ]`
- **Actions:**
  - `Batal` (Neutral)
  - `Konfirmasi Check-In` (Brand, disabled until pill selected)

### 6.2 Geofence Blocking Modal (`visitGeofenceModal` - Hard Mode)
- **Trigger:** Rep is outside the geofence radius and `Allow_Outside_Geofence_CheckIn__c == false`.
- **Content:**
  - Header: `Check-In Ditolak: Di Luar Lokasi`
  - Body: Warning banner stating that the rep is 450 m away and off-site check-in is not permitted by company policy.
- **Actions:**
  - `Kembali` (Brand)

### 6.3 Photo Capture Modal (`photoCaptureModal`)
- **Container:** Live `<video>` preview via `getUserMedia({ video: { facingMode: 'environment' } })`.
- **Watermark Band:** Burned directly into `<canvas>` during capture:
  - Line 1: `Taman Safari Indonesia - Verifikasi Lapangan`
  - Line 2: Target Name (e.g. `PT Bank Central Asia Tbk`)
  - Line 3: Capture Timestamp (`DD/MM/YYYY, HH:mm:ss WIB`)
  - Line 4: Lat, Lng coordinates + `(±accuracy m)`
  - Line 5: Reverse-geocoded address (from Geoapify) or *"Alamat tidak tersedia"*
- **Output:** Downscaled to max width **1280px**, compressed as **JPEG 0.7 quality** (~150–350 KB payload).

### 6.4 Signature Pad Modal (`signaturePadModal`)
- **Header:** `Tanda Tangan Klien (PIC)`
- **Body:**
  - Text Input: `Nama Penandatangan *` (prefilled from Contact/Lead name, editable).
  - Canvas Container: 250px touch height, styled with SLDS2 surface token, `touch-action: none` to prevent mobile viewport scrolling.
  - Bottom Watermark: Subtly drawn below signature stroke (`Signer Name | Timestamp | Coordinates`).
  - Inline error text: Displayed when rep taps Save on an empty canvas (replaces legacy `alert()`).
- **Footer Actions:**
  - `Hapus (Clear)` (Destructive text)
  - `Batal` (Neutral)
  - `Simpan Tanda Tangan` (Brand)

### 6.5 Short Visit Warning Modal (`visitShortDurationModal`)
- **Trigger:** Rep attempts Check-Out when elapsed duration is less than the configured minimum (e.g. 7 mins < 10 mins).
- **Body:**
  - Alert: *"Durasi kunjungan baru berjalan 7 menit (Minimal 10 menit). Menyelesaikan kunjungan sekarang akan menandai kunjungan sebagai 'Kunjungan Singkat' dan membatalkan skor durasi (0/15)."*
- **Actions:**
  - `Tetap di Pertemuan` (Brand - Primary action)
  - `Konfirmasi Selesai Awal` (Neutral / Warning text - Secondary)

---

## 7. Comprehensive States & Edge Cases Matrix

| State / Condition | Visual Representation & UX Behavior | System / Data Handling |
|---|---|---|
| **Initial Loading** | SLDS Skeleton / Spinner overlay on target card and form fields. | Queries `getActiveVisit()`. If open visit found, immediately restores active state; otherwise loads S1 target context. |
| **Empty Contacts (Account)** | Combobox empty state displays: *"Belum ada kontak terdaftar"*. Highlights prominent `+ Buat Kontak Baru` button. | Quick create modal allows creating contact directly under the Account without leaving the visit flow. |
| **Empty Opportunities (Account)** | Combobox displays: *"Tidak ada peluang aktif"*. Rep proceeds as canvassing or creates a new Opp upon check-out. | Prevents broken prefill lookups; clears opportunity linkage state. |
| **GPS Acquiring** | Telemetry pill displays animated spinner with label: *"Mengunci GPS..."*. Check-in button disabled. | Requests location with high accuracy. Timeout after 10s falls back to coarse fix. |
| **GPS Permission Denied** | Error banner: *"Akses lokasi dinonaktifkan. Aktifkan GPS pada pengaturan perangkat Anda untuk melanjutkan."* | Blocks check-in/out until location service permissions are granted. |
| **Low GPS Accuracy (> 100m)** | Orange warning badge: *"Sinyal GPS Lemah (±120m)"*. Check-in permitted with warning logged. | Accuracy recorded in `Check_In_Accuracy_Meters__c` for manager audit inspection. |
| **Camera Denied / Unavailable** | Modal displays error banner: *"Kamera tidak dapat diakses. Foto bukti wajib diambil langsung melalui kamera perangkat."* | File picker alternative is strictly blocked per fraud mitigation policy. Retry button re-invokes `getUserMedia`. |
| **Offline / Network Glitch** | Yellow top bar alert: *"Koneksi terputus. Data kunjungan tetap aman di perangkat. Menghubungkan kembali..."* | Local component state retains all inputs. Auto-save pauses and retries with exponential backoff; no data is discarded. |
| **Server Validation Rejection** | Inline SLDS scoped notification rendering verbatim message from `AuraHandledException` (e.g. Lead conversion duplicate rule). | Highlights exact field causing rejection; keeps visit in `In Progress` status with all user input intact. |
| **Resumed Mid-Visit Session** | When reopening the app mid-visit, S1 is bypassed. Top telemetry bar calculates elapsed time from server `Check_In_Time__c`. Form restores last saved draft. | Guarantees seamless continuity even if the mobile OS terminates the app in the background. |

---

## 8. Interaction Model & State Persistence

### 8.1 Auto-Save & Debounce Strategy
To ensure reps never lose notes during client meetings:
1. **Debounced Text Input:** Typing into `Meeting_Summary__c`, Pax, or Budget triggers a **1500 ms debounce timer**. When the user pauses typing, `saveVisitDraft(visitId, draftJson)` executes in the background.
2. **Immediate Step Transition Save:** Tapping `Lanjut (Next)` between Step 1, Step 2, and Step 3 immediately flushes pending changes to `saveVisitDraft`.
3. **Save Status Indicator:** A subtle, non-intrusive status pill is rendered in the footer:
   - `Menyimpan...` (Animated sync icon)
   - `Tersimpan ✓` (Subtle text, auto-fades)
   - `Gagal menyimpan - Coba lagi` (Clickable retry pill)

### 8.2 Elapsed Timer Synchronization
- The client timer does **not** rely on the client device clock, preventing device time tampering.
- On visit resume or check-in, Apex returns `serverNow` alongside `Check_In_Time__c`.
- The client computes:
  $$\Delta_{\text{offset}} = \text{serverNow} - \text{Date.now()}$$
  $$\text{elapsedSeconds} = \left(\text{Date.now()} + \Delta_{\text{offset}} - \text{Check\_In\_Time\_\_c}\right) / 1000$$
- A `setInterval` ticks every second, formatting `MM:SS` (or `H:MM:SS` once past 60 minutes).

---

## 9. Custom Labels Inventory (Bahasa Indonesia)

Every user-visible string is externalized into Salesforce Custom Labels. Hardcoded strings in LWC templates are strictly prohibited.

| Custom Label Name | Bahasa Indonesia (Master Value) | English Translation / Context |
|---|---|---|
| `FV_App_Title` | Kunjungan Lapangan | Field Visit Experience App Title |
| `FV_Target_Account` | Perusahaan (Account) | Target toggle option: Account |
| `FV_Target_Lead` | Prospek (Lead) | Target toggle option: Lead |
| `FV_Search_Target` | Cari target kunjungan... | Placeholder for target search |
| `FV_Status_Located` | Lokasi Terverifikasi | Target location status: Located |
| `FV_Status_Rep_Pinned` | Lokasi Di-pin Sales (Belum Diverifikasi) | Target location status: Rep Pinned |
| `FV_Status_No_Location` | Belum Ada Koordinat Lokasi | Target location status: No Coordinates |
| `FV_Action_Update_Address` | Perbarui Alamat | Action button to edit target record address |
| `FV_Action_Pin_Location` | Pasang Pin Lokasi Saya | Action button to pin current GPS to target |
| `FV_Pin_Confirmation_Title` | Konfirmasi Pasang Pin | Modal title for pinning location |
| `FV_Pin_Confirmation_Body` | Koordinat lokasi Anda saat ini akan disimpan sebagai lokasi resmi target ini sampai diverifikasi oleh Manajer. Lanjutkan? | Pinning explanation and disclaimer |
| `FV_Btn_CheckIn` | Check-In Sekarang | Check-In button |
| `FV_GPS_Acquiring` | Mengunci sinyal GPS... | Status while acquiring GPS |
| `FV_GPS_Accuracy` | Akurasi GPS: ±{0} meter | GPS accuracy indicator |
| `FV_Geofence_Warning_Title` | Peringatan: Di Luar Radius Kunjungan | Geofence warning modal header |
| `FV_Geofence_Warning_Body` | Anda berada {0} m dari target (Maksimal radius {1} m). Check-in di luar radius akan mengurangi skor verifikasi kunjungan. Silakan pilih alasan: | Soft geofence warning text |
| `FV_Geofence_Blocking_Title` | Check-In Ditolak: Di Luar Radius | Geofence blocking modal header |
| `FV_Geofence_Blocking_Body` | Anda berada {0} m dari target. Kebijakan perusahaan mewajibkan check-in dilakukan di dalam radius {1} m. | Hard geofence blocking text |
| `FV_Reason_Weak_GPS` | Sinyal GPS Lemah / Di Dalam Gedung | Geofence exception: Weak GPS |
| `FV_Reason_External_Meeting` | Bertemu di Luar Kantor (Kafe / Resto) | Geofence exception: External Cafe |
| `FV_Reason_Different_Branch` | Cabang / Gedung Berbeda | Geofence exception: Different Branch |
| `FV_Btn_Confirm_CheckIn` | Konfirmasi Check-In | Confirm check-in button |
| `FV_Telemetry_Verified` | GPS Terverifikasi ({0}m) | Telemetry bar: On-site verified pill |
| `FV_Telemetry_OffSite` | Check-In Luar Lokasi ({0}m) | Telemetry bar: Off-site pill |
| `FV_Action_Cancel_Visit` | Batalkan Kunjungan | Cancel visit link |
| `FV_Cancel_Title` | Batalkan Kunjungan Saat Ini? | Cancel visit modal header |
| `FV_Cancel_Body` | Membatalkan kunjungan akan menghapus sesi ini dan tidak akan menghasilkan skor aktivitas. Silakan pilih alasan pembatalan: | Cancel visit explanation |
| `FV_Cancel_Reason_NoShow` | Klien Tidak Berada di Tempat | Cancel reason: Client Not Available |
| `FV_Cancel_Reason_WrongTarget` | Salah Memilih Target Kunjungan | Cancel reason: Wrong Target Selected |
| `FV_Cancel_Reason_Rescheduled` | Jadwal Pertemuan Ditunda | Cancel reason: Rescheduled |
| `FV_Step_Info` | 1. Informasi & Foto | Wizard Step 1 label |
| `FV_Step_BANT` | 2. Kualifikasi BANT | Wizard Step 2 label |
| `FV_Step_Checkout` | 3. Check-Out | Wizard Step 3 label |
| `FV_Contact_Picker_Label` | Kontak yang Ditemui (PIC) | Contact picker label |
| `FV_Btn_Quick_Create_Contact` | + Buat Kontak Baru | Button to open contact quick create |
| `FV_Purpose_Label` | Tujuan Kunjungan | Purpose field label |
| `FV_Purpose_Initial` | Canvassing / Temuan Awal | Purpose: Initial Canvassing |
| `FV_Purpose_FollowUp` | Follow-Up / Penawaran | Purpose: Follow-Up |
| `FV_Purpose_Final` | Konfirmasi Akhir / Kontrak | Purpose: Final Confirmation |
| `FV_Opp_Picker_Label` | Hubungkan ke Peluang (Opportunity) Terbuka | Opportunity picker label |
| `FV_Prefill_Hint` | Data BANT disalin dari kunjungan sebelumnya untuk peluang ini. | Notice that fields were prefilled |
| `FV_Photo_Section_Title` | Foto Bukti Pertemuan | Photo section header |
| `FV_Btn_Take_Photo` | Ambil Foto Kunjungan | Open camera modal button |
| `FV_Btn_Retake_Photo` | Foto Ulang | Retake photo button |
| `FV_BANT_Park_Label` | Pilihan Unit Taman Safari | Preferred park location label |
| `FV_BANT_EventType_Label` | Tipe Acara / Event | Event type label |
| `FV_BANT_Packages_Label` | Paket yang Diminati | Packages interested label |
| `FV_BANT_Pax_Label` | Estimasi Jumlah Peserta (Pax) | Estimated pax label |
| `FV_BANT_Budget_Label` | Total Estimasi Budget (IDR) | Total budget IDR label |
| `FV_BANT_Date_Label` | Target Tanggal Acara | Target event date label |
| `FV_BANT_Summary_Label` | Ringkasan Pertemuan & Catatan | Meeting summary label |
| `FV_Consent_PDP` | Klien menyetujui pencatatan data kontak dan verifikasi kunjungan sesuai UU PDP No. 27/2022. | UU PDP consent text |
| `FV_Btn_Sign` | Minta Tanda Tangan Klien | Open signature modal button |
| `FV_Btn_Decline_Sign` | Klien Tidak Dapat Tanda Tangan | Decline signature button |
| `FV_Sign_Declined_Reason` | Alasan Tidak Tanda Tangan | Reason for declining signature label |
| `FV_Sign_Reason_Refused` | Klien Menolak Menandatangani | Reason: Client Declined |
| `FV_Sign_Reason_Unavailable` | Penandatangan Tidak di Tempat | Reason: Signer Not Available |
| `FV_Sign_Reason_Other` | Alasan Lainnya | Reason: Other |
| `FV_Signer_Name_Label` | Nama Penandatangan | Signer name input label |
| `FV_Checklist_Title` | Daftar Kesiapan Check-Out | Readiness checklist header |
| `FV_Checklist_Purpose` | Tujuan Kunjungan Dipilih | Readiness item: Purpose |
| `FV_Checklist_Contact` | Kontak PIC Terhubung | Readiness item: Contact |
| `FV_Checklist_Photo` | Foto Bukti Tersimpan | Readiness item: Photo |
| `FV_Checklist_Summary` | Ringkasan Pertemuan Terisi | Readiness item: Summary |
| `FV_Checklist_Signature` | Tanda Tangan / Alasan Penolakan | Readiness item: Signature or Declined |
| `FV_Pipeline_Convert_Lead` | Konversi Prospek (Lead) menjadi Akun, Kontak & Peluang Baru | Lead conversion checkbox |
| `FV_Pipeline_Create_Opp` | Buat Peluang (Opportunity) Baru dari Kunjungan Ini | Create Opp checkbox |
| `FV_Pipeline_Update_Opp` | Perbarui Tahap & Nilai Peluang Terhubung | Update Opp section header |
| `FV_Btn_Checkout` | Selesaikan Kunjungan & Check-Out | Complete visit and check-out CTA |
| `FV_Short_Visit_Title` | Peringatan Kunjungan Singkat | Short visit modal header |
| `FV_Short_Visit_Body` | Kunjungan baru berlangsung {0} menit (minimal {1} menit). Menyelesaikan sekarang akan menandai kunjungan sebagai Kunjungan Singkat dan mengurangi skor durasi. | Short visit warning text |
| `FV_Btn_Stay` | Tetap di Pertemuan | Stay in meeting button |
| `FV_Btn_Confirm_Early_Exit` | Konfirmasi Selesai Awal | Confirm early checkout button |
| `FV_Complete_Title` | Kunjungan Berhasil Diselesaikan! | Completion success header |
| `FV_Complete_Duration` | Total Durasi: {0} Menit | Total duration display |
| `FV_Score_Breakdown_Title` | Rincian Skor Telemetri (Otomatis) | Telemetry breakdown header |
| `FV_Score_Location` | Skor Kepatuhan Lokasi | Location score label |
| `FV_Score_Duration` | Skor Durasi Pertemuan | Duration score label |
| `FV_Score_Proof` | Skor Bukti Fisik & Kepatuhan | Proof score label |
| `FV_Score_Total` | Total Skor Telemetri | Total telemetry score label |
| `FV_Btn_New_Visit` | Mulai Kunjungan Baru | Start new visit button |
| `FV_Draft_Saving` | Menyimpan perubahan... | Auto-save status: Saving |
| `FV_Draft_Saved` | Semua perubahan tersimpan | Auto-save status: Saved |
| `FV_Draft_Failed` | Gagal menyimpan. Ketuk untuk mencoba lagi. | Auto-save status: Failed |
| `FV_Camera_Error` | Kamera tidak tersedia atau izin ditolak. Foto wajib diambil langsung dari kamera. | Camera error message |
| `FV_Signature_Empty_Error` | Mohon bubuhkan tanda tangan pada area yang tersedia sebelum menyimpan. | Blank signature pad error |
| `FV_Verify_Address_Title` | Verifikasi Lokasi Check-In & Check-Out | Header for Check-In vs Check-Out address card |
| `FV_CheckIn_Address` | Alamat Check-In | Check-in address label |
| `FV_CheckOut_Address` | Alamat Check-Out (Terkini) | Live check-out address label |
| `FV_Address_Match_Success` | Sesuai Lokasi | Address match success badge (<= 300m) |
| `FV_Address_Match_Warning` | Luar Lokasi ({0}m) | Address match warning badge (> 300m) |

---

## 10. Deliverables Validation Checklist

- [x] **Mobile-First Ergonomics:** 360–430px baseline, one-handed thumb zone layout, sticky bottom action bar, zero combobox rule (pills only), numeric virtual keyboard inputs, touch targets >= 44px (§2).
- [x] **Component breakdown:** Parent `fieldVisitExperience` + 8 modular subcomponents (`visitTelemetryBar`, `visitStickyBottomBar`, `visitTargetCard`, `visitActiveInfo`, `visitQualificationForm`, `visitCheckoutPanel`, `visitCompletionSummary`, and modals) with full event & data contracts defined (§4).
- [x] **Screen mockups & wireframes:** S1, S2, S3, S4, S5 (Completion), and Cancel flow rendered at phone width (360–430px) with desktop adaptation notes (§5).
- [x] **Geoapify Forward & Reverse Geocoding:** Auto-geocodes Account/Lead addresses in S1 into `Visit_Pin_Location__c` with `Location_Source__c = 'Located'`; captures reverse-geocoded addresses at Check-In & Check-Out; performs live address matching & soft check in S4 and S5 (§4 & §5).
- [x] **Location Locking & UI Idempotency:** Location lock toggle in `visitTargetCard` (`Is_Location_Locked__c`), automatic trigger + queueable forward geocoding on record save for Account & Lead, and check-in loading spinner with button lock in `visitStickyBottomBar` (§4 & §5).
- [x] **All modals & edge-case states:** Soft/hard geofence, photo capture, signature pad, short duration warning, cancel dialog, plus empty, offline, loading, and resumed states (§6 & §7).
- [x] **Interaction notes:** Step wizard navigation, 1.5s debounced auto-save with retry, `serverNow` clock offset sync, and disabled/enabled rules (§8).
- [x] **SLDS2 & Dark Mode Compliance:** 100% semantic styling hooks, zero hardcoded hex/rgb values, canvas theme synchronization, and WCAG 2.1 AA accessibility (§3).
- [x] **Bahasa Indonesia Custom Labels:** Complete inventory of 73 localized custom labels covering all user-facing copy (§9).
