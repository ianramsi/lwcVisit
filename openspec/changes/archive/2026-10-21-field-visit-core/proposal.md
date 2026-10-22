# Proposal

## Why

Taman Safari's ~100 corporate sales reps have no reliable record of where they went, how long they stayed, or what they learned. The v1 check-in POC (Event-based, client-trusted distance, free-text BANT, hard blocks) proved the idea but cannot support the governance and pipeline goals in `Taman_Safari_Spec.md`. This change replaces v1 with a `Visit_Form__c`-centred visit engine that captures verifiable telemetry, live photo and client-signature proof, and structured BANT + package data, then bridges each visit into pipeline and produces a deterministic telemetry score. AI scoring and the manager audit map follow in separate changes.

## What Changes

- **BREAKING** Retire v1: `geoCheckinPanel`, `geoCheckoutPanel`, `geoCheckinHistory`, `salesforceCheckinMaps`, `salesforceCheckoutMaps`, `checkOutLocation`, `CheckInService`, `Geolocation_Controller` and the org-only `DiscoveryAIReviewQueueable`. Existing v1 data (1 test Event in the scratch org) is not migrated. Remove the `OpenRouter_API_Key` / `OpenRouter_Model` Custom Labels and rotate that key.
- Reuse `photoCaptureModal` (live camera via `getUserMedia`, no gallery/EXIF) and `signaturePadModal`; reuse the Haversine logic and `geoapifyController` reverse geocoding for watermarks.
- Add `Field_Sales_Config__mdt` with an org-default record: geofence radius (300 m), allow-outside-geofence switch, minimum visit duration (10 min), drive-by distance (1000 m), stale-visit hours (12), AI alert threshold (55; consumed by change 2).
- Add `Visit_Form__c` with relationship, check-in/out telemetry, proof, BANT/package, and telemetry-score fields. Add proof metadata fields on `ContentVersion` (`Proof_Type__c`, capture time/location, SHA-256 hash).
- Add one stateful LWC (App/Home/Tab/Record page) with four states: target selection + geofence pre-check, active visit (timer, location pill, contact, purpose, live photo), BANT + package form with PDP consent and client signature, and check-out with pipeline action.
- **Server is the source of truth**: Apex recomputes distance and geofence status from raw coordinates and stamps all times; client-sent distance/inside flags are ignored.
- Spec deviations agreed in exploration:
  - Photo: live capture only. EXIF fields become `Photo_Captured_At__c` / `Photo_Location__c`; `Is_Old_Photo__c` and the EXIF-missing deduction are dropped; SHA-256 duplicate check is kept as an API-replay guard and fraud flag.
  - Client signature (signer name, time, location, or declined + reason) is captured as visit proof.
  - Short visits (< 10 min) are a soft warning + penalty, not a hard block.
  - Target pinning only when the target has no coordinates; pinned targets are marked and cap location points at 12; only managers/admins can move an existing pin.
  - Completed visits are locked against rep edits.
  - A nightly job cancels visits left `In Progress` > 12 h; a rep can hold only one open visit.
  - Complete location-score matrix (20 / 12 / 10 / 5) and Physical Proof split (photo 6, client signature 5 or declined 2, contact + PDP consent 4).
- Check-out transaction: duration and short-visit flag, check-out distance, duplicate-photo check, `Event` logging, Lead conversion or Opportunity create/update, and `Telemetry_Score__c` (0–50).

## Capabilities

### New Capabilities
- `field-sales-config`: Org-level governance settings that admins tune without code.
- `visit-geofence`: Target coordinate resolution, rep pinning rules, and server-side distance / on-site evaluation at check-in and check-out.
- `field-visit-lifecycle`: Visit states from check-in to completion or cancellation, resume of an open visit, duration and short-visit handling, one-open-visit rule, post-completion lock, stale-visit cancellation.
- `visit-proof`: Live photo capture with watermark, compression and duplicate detection; client signature capture or declined reason.
- `visit-qualification`: Visit purpose, contact selection / quick create, structured BANT and package capture, meeting summary, PDP consent.
- `visit-pipeline-bridge`: Event logging and Lead conversion / Opportunity creation or update at check-out.
- `visit-telemetry-score`: Deterministic 0–50 score from location, duration, and physical proof.

### Modified Capabilities
<!-- None: no specs exist yet in openspec/specs/. -->

## Impact

- **Metadata (new):** `Field_Sales_Config__mdt` + default record; `Visit_Form__c` (fields, layouts, validation rules, list views, tab); `ContentVersion` custom fields; `Location_Source__c` on Account/Contact/Lead; permission sets for reps and managers; scheduled Apex for stale visits.
- **Design split:** `design.md` covers the technical design (data model, Apex, security, LWC ↔ Apex contract). The LWC's UX and visual design is produced by a separate Design Agent from `lwc-design-brief.md`; LWC build tasks wait on that output.
- **Code (new):** visit LWC; Apex controller + services (geofence, check-in/out, proof upload, pipeline bridge, telemetry scoring) with tests.
- **Code (removed):** the v1 components and classes listed above, and their tests.
- **Dependencies:** Geoapify reverse geocoding (existing); Salesforce Mobile App camera access via `getUserMedia` on iOS and Android (must be verified on devices).
- **Org:** POC targets the `tamansafari` scratch org; production rollout needs `User.ManagerId` populated and standard address geocoding (Data Integration Rules) enabled.

## Follow-up Changes

Continue with these once `field-visit-core` is implemented and archived:

1. **`visit-ai-scoring`** (change 2): Salesforce → n8n (`https://n8n.langitkreasi.com`, workflow `cyJZOb93rZb7boWV`) via a Queueable callout behind a Named Credential; OpenAI scoring (consistency 0–20, summary 0–30, Indonesian audit summary, prompt-injection flag); write-back through an Apex REST endpoint using n8n credential `SF_TamanSafari` and a least-privilege integration user; scoring status Pending → Sent → Scored / Failed with retry; verification tier, investigation status, and manager notifications (Task, bell, email) driven by `Field_Sales_Config__mdt`. Payload excludes PII; UU PDP cross-border review needed before production.
2. **`visit-audit-map`** (change 3): `visitAuditMap` LWC on the `Visit_Form__c` record page with target, check-in, check-out and photo pins, fraud/short-visit/off-site alert badges, and past client signatures from the same contact shown side by side.
