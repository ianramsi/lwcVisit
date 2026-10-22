# Tasks

## 1. Custom Labels & Apex Controller

- [x] 1.1 Add Custom Labels for map pin titles, anomaly badges, and verification panel in Bahasa Indonesia to `CustomLabels.labels-meta.xml` and verify with `sf project deploy start --dry-run`.
- [x] 1.2 Implement `VisitAuditController.cls` with `AuditMapDTO`, `MapMarkerDTO`, system-mode query, target coordinate resolution via `VisitGeofenceService.loadTarget`, and FLS check (`Visit_Verification_Tier__c.isAccessible()`) to strip manager-only fields for reps. Verify via anonymous Apex dry-run script loading VF-000065.

## 2. LWC Implementation

- [x] 2.1 Hand off `lwc-design-brief.md` to Design Agent and obtain UI layout specifications, component structure, and wireframes.
- [x] 2.2 Implement `visitAuditMap` LWC (`visitAuditMap.html`, `visitAuditMap.js`, `visitAuditMap.css`, `visitAuditMap.js-meta.xml`) with `<lightning-map>` rendering up to 5 markers, anomaly alert badges banner, manager verification summary, and SLDS2 styling. Verify component compilation and dry-run deployment.

## 3. FlexiPage & Org Deployment

- [x] 3.1 Create `Visit_Form_Record_Page.flexipage-meta.xml` embedding `visitAuditMap`, standard record detail sections, and the `Retry_AI_Scoring` quick action, configured as Org Default for `Visit_Form__c`. Verify with `sf project deploy start --dry-run`.
- [x] 3.2 Deploy all metadata (CustomLabels, `VisitAuditController`, `visitAuditMap`, `Visit_Form_Record_Page`) to the `tamansafari` scratch org. Verify deploy succeeds cleanly.

## 4. Verification & Hardening

- [x] 4.1 Verify manager view on flagged visit VF-000065 (`a03Bh00000KnkKlIAJ`) logged in as Team Lead Demo (`005Bh000006MpN0IAK`): confirm map markers, anomaly badges (off-site, short visit), verification tier, fraud reasons, and AI audit summary are visible.
- [x] 4.2 Verify rep view on VF-000065 logged in as Sales User (`005Bh000006LFYbIAO`): confirm map markers are visible while verification tier, fraud reasons, AI summary, and AI injection badges are hidden.
- [x] 4.3 Verify on-site verified visit VF-000066 (`a03Bh00000Ko2r9IAB`): confirm verified tier display with no false anomaly badges.
- [x] 4.4 Document demo shortcuts and production items in `openspec/changes/visit-audit-map/production-notes.md`.
