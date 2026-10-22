# Proposal

## Why

Managers and admins can view a completed visit's telemetry fields, fraud flags, and AI scores, but they have no spatial overview that relates the target, check-in, check-out, photo, and signature locations to one another. The audit map gives them an at-a-glance visual that surfaces distance anomalies and fraud indicators directly on a map, alongside the verification tier and AI audit summary. Reps see a simpler, pin-only map for their own orientation. This is the agreed follow-up item 2 from `field-visit-core`.

## What Changes

- Add `visitAuditMap` LWC on the `Visit_Form__c` Lightning record page. Displays up to 5 map pins (target, check-in, check-out, photo capture, signature capture), each with contextual detail in the marker description.
- Add alert badges above the map for fraud and telemetry anomalies: `Is_Duplicate_Photo__c`, `Is_Outside_Geofence__c`, `Is_Short_Visit__c`, `Is_Check_Out_Location_Missing__c`, `AI_Injection_Suspected__c`. Badges and `Fraud_Flag_Reasons__c` are visible only to managers/admins (respects FLS).
- Add a verification panel beside or below the map showing `Visit_Verification_Tier__c`, `Fraud_Flag_Reasons__c`, `AI_Audit_Summary__c`, and `Investigation_Status__c`. This panel is hidden from reps (no FLS on those fields).
- Add an Apex controller method that loads all map data in a single wire call, resolving target coordinates via the existing `VisitGeofenceService.loadTarget` logic. Query runs in system mode for fields reps lack FLS on; the response omits manager-only data when the running user is a rep.
- Create the `Visit_Form__c` Lightning Record Page (FlexiPage), place the audit map component, and retain the existing page-layout sections (AI Score, Verification) and the `Retry_AI_Scoring` quick action.
- The component is strictly read-only — investigation actions (`Excused / Valid`, `Rejected / Fake Visit`) remain on the standard page layout.
- Past-signature comparison is deferred (not in scope for this change).
- All UI copy is in Bahasa Indonesia via Custom Labels with `FV_` prefix.

## Capabilities

### New Capabilities
- `visit-audit-map`: Visual spatial audit of a completed visit on a map — pins, alert badges, and a manager-only verification summary panel — surfaced on the Visit_Form__c record page.

### Modified Capabilities
<!-- None. The audit map reads existing data; no spec-level behavior of visit-proof,
     visit-geofence, visit-telemetry-score, or visit-verification-routing changes. -->

## Impact

- **Metadata (new):** `Visit_Form__c` Lightning Record Page (FlexiPage) with org-default assignment; Custom Labels for map and badge strings.
- **Code (new):** `visitAuditMap` LWC; Apex method in `VisitController` (or a new `VisitAuditController`) for map data; system-mode query for manager-only fields with FLS-based response filtering.
- **Existing code reused:** `VisitGeofenceService.loadTarget` (target coordinate resolution), `fieldVisitUtils` (shared LWC helpers), `visitTelemetryBar` / `visitTargetCard` / `visitCompletionSummary` as design references.
- **Security:** FLS on `Visit_Verification_Tier__c`, `Fraud_Flag_Reasons__c`, `AI_Audit_Summary__c`, `Investigation_Status__c` already blocks reps; the Apex response and LWC conditionally render the verification panel only when the user has access.
- **Dependencies:** `lightning-map` (standard component, Google Maps). Must verify marker limit (5), custom marker styling, and Salesforce Mobile App behaviour.
- **Design split:** `design.md` covers data access, Apex, security, and the FlexiPage. A separate `lwc-design-brief.md` is handed to the Design Agent for UX and visual design, following the pattern from change 1.
