# Design

> Motivation: `proposal.md`. Behavior: `specs/visit-audit-map/spec.md`.
> Builds on `field-visit-core` (change 1) and `visit-ai-scoring` (change 2).

## Context

- `Visit_Form__c` captures spatial telemetry at check-in (`Check_In_Location__c`), check-out (`Check_Out_Location__c`), photo capture (`Photo_Location__c`), and client signature capture (`Signature_Location__c`).
- Target coordinates are held on parent `Account` or `Lead` records (`BillingLatitude/Longitude`, `ShippingLatitude/Longitude`, or `Visit_Pin_Location__c`).
- Currently, `Visit_Form__c` has no Lightning Record Page (FlexiPage); it relies entirely on the standard classic page layout `Visit_Form__c-Visit Form Layout`.
- Security constraints:
  - Reps have read-only access to their own visits and scores, but **no FLS** on `Visit_Verification_Tier__c`, `Fraud_Flag_Reasons__c`, `AI_Audit_Summary__c`, `Investigation_Status__c`, or `AI_Injection_Suspected__c`.
  - In Salesforce, executing SOQL containing columns without FLS in user mode fails with `No such column`.
  - Therefore, the Apex controller must query in system mode (`WITH SYSTEM_MODE`) and enforce visibility programmatically based on user FLS/permissions before returning data to the LWC.
- Locked visits: Completed visits are locked by trigger (`VisitLock`). The audit map is strictly read-only and performs zero DML. Investigation workflow actions remain on the standard record page layout.
- Past-signature comparison is deferred out of scope per user decision.

## Goals / Non-Goals

**Goals:**
- Provide an intuitive, spatial audit view on `Visit_Form__c` record pages via a dedicated LWC (`visitAuditMap`).
- Show up to 5 location markers: Target, Check-In, Check-Out, Photo Capture, and Signature Capture.
- Display contextual anomaly badges above the map for quick triage.
- Surface a manager-only verification panel with tier, fraud reasons, AI audit summary, and investigation status without leaking sensitive audit data to sales reps.
- Load all map, badge, and verification data in a single efficient Apex wire call.
- Provide a `Visit_Form_Record_Page` FlexiPage assigned as org default, retaining the existing layout sections and `Retry_AI_Scoring` quick action.
- Ensure full mobile and desktop responsiveness using SLDS2 design tokens and Custom Labels in Bahasa Indonesia.

**Non-Goals:**
- Allowing reps to view fraud flag reasons, AI audit summary, prompt injection status, or verification tier.
- Inline editing or mutating visit records from the map component (investigations are handled via standard page layout fields).
- Comparing historical client signatures (deferred).
- Re-geocoding or altering target location coordinates from this component.

## Decisions

### D1. Component Architecture & Split

Following the pattern from change 1:
- `design.md` (this document) specifies the Apex controller, DTO contract, security/FLS enforcement, FlexiPage layout, and custom label mappings.
- `lwc-design-brief.md` acts as the handoff brief for the **Design Agent** to detail UI composition, marker aesthetics, badge treatments, and mobile responsiveness.

Component Structure:
```
Visit_Form_Record_Page (FlexiPage)
  └── visitAuditMap (LWC Orchestrator)
        ├── Badges Container (Anomaly alert pills)
        ├── Map Container (lightning-map with up to 5 markers)
        └── Verification Panel (Manager-only verification tier & audit summary)
```

### D2. Apex Controller & Data Contract (`VisitAuditController.cls`)

A dedicated `VisitAuditController` class (`public with sharing`) handles read-only retrieval of the audit payload in a single method.

```java
public with sharing class VisitAuditController {
    @AuraEnabled(cacheable=true)
    public static AuditMapDTO getVisitAuditData(Id visitId) { ... }
}
```

#### DTO Definition (`AuditMapDTO`)

```java
public class AuditMapDTO {
    @AuraEnabled public Id visitId;
    @AuraEnabled public String visitName;
    @AuraEnabled public String status;
    @AuraEnabled public Boolean isManagerView; // true if running user has FLS on Visit_Verification_Tier__c

    // Map markers
    @AuraEnabled public List<MapMarkerDTO> markers;

    // Badges (telemetry anomalies visible to all who see the visit)
    @AuraEnabled public Boolean isOutsideGeofence;
    @AuraEnabled public String geofenceExceptionReason;
    @AuraEnabled public Boolean isShortVisit;
    @AuraEnabled public Boolean isDuplicatePhoto;
    @AuraEnabled public Boolean isCheckOutLocationMissing;

    // Badges & Verification Data (Manager-only: populated ONLY if isManagerView == true)
    @AuraEnabled public Boolean aiInjectionSuspected;
    @AuraEnabled public String verificationTier;
    @AuraEnabled public List<String> fraudFlagReasons;
    @AuraEnabled public String aiAuditSummary;
    @AuraEnabled public String investigationStatus;
    @AuraEnabled public String investigationNotes;
    @AuraEnabled public Integer totalVisitScore;
    @AuraEnabled public Integer telemetryScore;
}

public class MapMarkerDTO {
    @AuraEnabled public String key; // 'target', 'checkIn', 'checkOut', 'photo', 'signature'
    @AuraEnabled public String title;
    @AuraEnabled public String description;
    @AuraEnabled public Double latitude;
    @AuraEnabled public Double longitude;
    @AuraEnabled public String icon;
    @AuraEnabled public String badgeText;
}
```

#### Security & FLS Query Pattern
To prevent SOQL runtime errors for reps while ensuring managers see all fields:
1. Apex queries `Visit_Form__c` using `AccessLevel.SYSTEM_MODE` for the audit fields.
2. The controller checks `Schema.sObjectType.Visit_Form__c.fields.Visit_Verification_Tier__c.isAccessible()`.
3. If `false` (rep context), `isManagerView` is set to `false`, and `aiInjectionSuspected`, `verificationTier`, `fraudFlagReasons`, `aiAuditSummary`, `investigationStatus`, and `investigationNotes` are stripped/left `null`.

### D3. Map Markers Specification (Up to 5 Pins)

The map displays up to 5 markers using `<lightning-map>`:

1. **Target Location Pin (`target`)**:
   - Resolved using `VisitGeofenceService.loadTarget(visit.Account__c != null ? visit.Account__c : visit.Lead__c)`.
   - Coordinate selection: If multiple coordinates exist on the target (e.g. billing and shipping), selects the coordinate closest to the check-in point (or first available).
   - Description includes: Target name, full address, location source (`Location_Source__c`).
2. **Check-In Pin (`checkIn`)**:
   - Location: `Check_In_Location__Latitude__s`, `Check_In_Location__Longitude__s`.
   - Description includes: Check-in time (localized), distance to target (`Check_In_Distance_Meters__c`), GPS accuracy (`Check_In_Accuracy_Meters__c`), address (`Check_In_Address__c`).
3. **Check-Out Pin (`checkOut`)**:
   - Location: `Check_Out_Location__Latitude__s`, `Check_Out_Location__Longitude__s`.
   - Omitted if `Is_Check_Out_Location_Missing__c == true` or coordinates are null.
   - Description includes: Check-out time, duration (`Visit_Duration_Minutes__c`), distance from check-in (`Check_Out_From_Check_In_Meters__c`), address (`Check_Out_Address__c`).
4. **Photo Capture Pin (`photo`)**:
   - Location: `Photo_Location__Latitude__s`, `Photo_Location__Longitude__s`.
   - Omitted if `Photo_Location__c` is null.
   - Description includes: Photo capture timestamp (`Photo_Captured_At__c`), SHA-256 hash status (`Is_Duplicate_Photo__c`).
5. **Signature Capture Pin (`signature`)**:
   - Location: `Signature_Location__Latitude__s`, `Signature_Location__Longitude__s`.
   - Omitted if `Signature_Location__c` is null or signature was declined.
   - Description includes: Signer name (`Signed_By_Name__c`), capture timestamp (`Signature_Captured_At__c`), distance from check-in (`Signature_Distance_From_Check_In_Meters__c`).

### D4. Anomaly Alert Badges

Badges render in a banner above the map. Each badge consists of an SLDS utility icon, warning styling, and descriptive label:
- **Outside Geofence**: `Is_Outside_Geofence__c == true` → Red/Amber badge with exception reason if provided.
- **Short Visit**: `Is_Short_Visit__c == true` → Amber badge showing duration vs min duration.
- **Duplicate Photo**: `Is_Duplicate_Photo__c == true` → Red badge indicating duplicate image hash.
- **Missing Check-Out Location**: `Is_Check_Out_Location_Missing__c == true` → Amber badge indicating GPS was unavailable at check-out.
- **Suspected AI Manipulation** (Manager-only): `AI_Injection_Suspected__c == true` → Red alert badge indicating prompt injection attempt.

### D5. Manager Verification Panel

Positioned alongside or directly below the map:
- Only rendered when `dto.isManagerView == true`.
- **Verification Tier Badge**:
  - `Verified` → Success green styling
  - `Coaching Needed` → Warning amber styling
  - `Flagged for Investigation` → Error red styling
- **Scores**: Shows Total Visit Score (0–100) and Telemetry Score (0–50).
- **Fraud Flag Reasons**: Unpacks multi-select picklist into discrete alert chips.
- **AI Audit Summary**: Formatted markdown/text block showing Indonesian audit rationale.
- **Investigation Status & Notes**: Read-only display of status and manager review notes.

### D6. FlexiPage: `Visit_Form_Record_Page`

Create `force-app/main/default/flexipages/Visit_Form_Record_Page.flexipage-meta.xml`:
- Template: Standard Header and Two Columns (`flexipage:recordPageTwoColumnsTemplateDesktop` or header + main/sidebar).
- Main Region:
  - `visitAuditMap` component positioned prominently at the top.
  - Standard Record Detail / Field Sections below.
- Right/Sidebar Region:
  - Activities / Activity Timeline.
  - Related Files & ContentDistribution.
- Quick Actions:
  - Header actions include `Visit_Form__c.Retry_AI_Scoring` and standard Edit/Delete/Change Owner.
- Org-default activation for `Visit_Form__c` object.

## Risks / Trade-offs

- **[Risk] Location coordinates unavailable indoors or denied**
  → *Mitigation*: Map pins are strictly conditional. If photo, signature, or check-out GPS was unavailable, their pins are omitted gracefully with an informative badge or marker note.
- **[Risk] `lightning-map` mobile responsiveness**
  → *Mitigation*: Ensure container sets height and width appropriately for phone viewports (SLDS responsive utility classes). Mobile users can tap markers to view the popup detail cards.
- **[Risk] Rep field leakage via API inspection**
  → *Mitigation*: FLS filtering occurs server-side in `VisitAuditController`. Sensitive fields are nullified before the payload is serialized across the wire.
- **[Risk] Demo mode skips Apex tests**
  → *Mitigation*: Verification via `sf project deploy start --dry-run` and anonymous Apex scripts. Test class creation tracked in `production-notes.md`.

## Migration Plan

1. Deploy new Custom Labels for audit map and badge text.
2. Deploy Apex controller `VisitAuditController.cls`.
3. Hand off `lwc-design-brief.md` to Design Agent for LWC template/CSS implementation.
4. Deploy `visitAuditMap` LWC.
5. Deploy `Visit_Form_Record_Page.flexipage-meta.xml` and assign as Org Default.
6. Verify rendering in scratch org `tamansafari` across manager (`Team Lead Demo`) and rep (`Sales User`) profiles.
