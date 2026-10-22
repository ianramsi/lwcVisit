# Production Notes: Visit Audit Map (`visitAuditMap`)

## 1. Overview & Architecture

The `visitAuditMap` feature delivers an interactive spatial audit and verification capability on the `Visit_Form__c` Lightning Record Page (`Visit_Form_Record_Page`). It provides immediate spatial orientation across up to 5 location markers, high-contrast anomaly visibility, and strict role-aware disclosure between Sales Managers and Sales Reps.

### Core Components
1. **Apex Controller**: `VisitAuditController.cls`
   - Single wire endpoint `@AuraEnabled(cacheable=true) public static AuditMapDTO getVisitAuditData(Id visitId)`.
   - Security: Queries `Visit_Form__c` in `SYSTEM_MODE` to avoid `No such column` SOQL errors for Sales Reps, while strictly inspecting `Schema.sObjectType.Visit_Form__c.fields.Visit_Verification_Tier__c.isAccessible()` before serializing sensitive manager fields.
   - Resolves target coordinates using `VisitGeofenceService.loadTarget` with Haversine nearest-coordinate selection (`GeoUtil.haversine`).
2. **LWC Component**: `visitAuditMap` (`.html`, `.js`, `.css`, `.js-meta.xml`)
   - Uses `<lightning-map>` with `list-view="hidden"` rendering up to 5 markers: Target (`standard:address`), Check-In (`standard:location`), Check-Out (`standard:task`), Photo Capture (`standard:photo`), Signature Capture (`standard:contract`).
   - Anomaly Alert Badges banner: Displays high-contrast pills for Off-Site Check-in, Short Visit, Duplicate Photo, Missing Check-Out GPS, and Suspected AI Injection.
   - Responsive Layout: Side-by-side (Map 58% / Verification Panel 42%) on screens >= 1024px, gracefully collapsing to an ergonomic stacked view on mobile/tablets.
   - Mobile & SLDS Map Height Optimization: `--slds-c-map-height: 100%` ensures `<lightning-map>` canvas expands to completely fill its container without trailing blank space. On mobile (< 768px), map height is tuned to 280px for comfortable touch scrolling.
   - Salesforce Mobile App Support: Configured with `<supportedFormFactor type="Small" />` in `.js-meta.xml`.
   - Manager Verification Panel: Displays Verification Tier (`Terverifikasi`, `Perlu Pembinaan`, `Perlu Investigasi`), Total Score (100 pts), Telemetry Score (50 pts), Fraud Reasons tag cloud, AI Audit Summary box, and read-only Investigation details.
   - Strict read-only posture and full localization via Custom Labels in Bahasa Indonesia.
3. **Record Page (FlexiPage)**: `Visit_Form_Record_Page.flexipage-meta.xml`
   - Configured as Org Default on `Visit_Form__c` for both Desktop (`Large`) and Mobile (`Small`).
   - Integrates `visitAuditMap` prominently in the main region above the standard record detail tabs, preserving the `Retry_AI_Scoring` quick action in the header.

---

## 2. Demo Shortcuts & Verification

### Scratch Org Demo Records
- **Flagged Visit (Anomaly & Investigation Review)**:
  - Record Name: `VF-000065`
  - Record Id: `a03Bh00000KnkKlIAJ`
  - Target: *Sakarep Been*
  - Characteristics: Check-in outside geofence (2.8 km away), short visit (< 10 minutes), AI tier *Flagged for Investigation*, fraud reason *"Off-site check-in with short visit"*, score 28/100.
  - Expected Display:
    - **Manager View** (`Team Lead Demo`): 5 map markers, 2 anomaly alert badges (*Check-In di Luar Geofence*, *Kunjungan Singkat (< 10 mnt)*), crimson tier badge (*Perlu Investigasi*), fraud pill (*Off-site check-in with short visit*), and AI audit narrative.
    - **Rep View** (`Sales User`): 5 map markers, 2 telemetry anomaly badges; Verification Panel is completely hidden.

- **Clean Verified Visit (On-Site Benchmark)**:
  - Record Name: `VF-000066`
  - Record Id: `a03Bh00000Ko2r9IAB`
  - Target: *Kopdes Inc.*
  - Characteristics: On-site check-in, normal duration, genuine proof, AI tier *Verified*, score 93/100.
  - Expected Display: 5 on-site map markers, zero anomaly badges, emerald green tier badge (*Terverifikasi*), no fraud pills.

### Quick Navigation Command
To open the flagged demo record directly in your browser:
```bash
sf org open -p /lightning/r/Visit_Form__c/a03Bh00000KnkKlIAJ/view
```

---

## 3. Production Hardening Items

When preparing to deploy this change to Staging and Production:

1. **Apex Test Suite (`VisitAuditControllerTest.cls`)**:
   - Write comprehensive test methods asserting:
     - `getVisitAuditData_asManager_returnsVerificationData()`
     - `getVisitAuditData_asRep_stripsSensitiveAuditFields()` using `System.runAs(repUser)`
     - `getVisitAuditData_missingLocations_omitsPinsGracefully()`
     - `getVisitAuditData_targetMultiCoordinates_picksClosestCoordinate()`
   - Target minimum 90%+ code coverage.
2. **Reverse-Geocoding Resilience**:
   - `Check_In_Address__c` and `Check_Out_Address__c` are populated asynchronously or during telemetry capture. If coordinates are available but geocoded address is blank, the map marker falls back to coordinate display without UI errors.
3. **FlexiPage Activation in Managed/Production Environments**:
   - Ensure the `actionOverrides` for `View` on `Visit_Form__c` in `Visit_Form__c.object-meta.xml` are packaged or assigned via Org Default Lightning App Builder settings.
4. **Custom Labels Catalog**:
   - Maintain all labels under prefix `FV_Badge_*` and `FV_AuditMap_*` in `CustomLabels.labels-meta.xml`.
