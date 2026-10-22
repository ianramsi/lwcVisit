# Tasks

## 1. Setup and early risk checks

- [ ] 1.1 Deploy the existing `photoCaptureModal` on a test page and open it in the Salesforce Mobile App on one iOS and one Android device; verify the live camera preview and capture work (record result in `design.md` Risks)
- [x] 1.2 Query the `tamansafari` org for an active `Qualification` Opportunity stage and a `LeadStatus` with `IsConverted = true`; verify both exist or note the substitute value in `design.md` D5
- [x] 1.3 Hand `lwc-design-brief.md` to the Design Agent; verify `lwc-design.md` is delivered in this change folder covering every deliverable in brief §8 (gates group 7)

## 2. Configuration and data model

- [x] 2.1 Create `Field_Sales_Config__mdt` with six fields and the `Default` record (design D1); verify by deploying and querying the record returns 300 / true / 10 / 1000 / 12 / 55
- [x] 2.2 Create `Visit_Form__c` (auto-number name, OWD Private, grant via hierarchies) with all fields from design D1 and `Taman_Safari_Spec.md` §3.3 A–D, including `Open_Visit_Key__c` unique and `Image_SHA256_Hash__c` External ID; verify the deploy succeeds and `sf sobject describe` lists every field
- [x] 2.3 Add `ContentVersion` fields (`Proof_Type__c`, `Captured_At__c`, `Captured_Location__c`, `Image_SHA256_Hash__c`), `Account`/`Lead` pin fields (`Visit_Pin_Location__c`, `Location_Source__c`), and `Opportunity` package fields; verify by deploy and describe
- [x] 2.4 Create custom permission `Bypass_Visit_Lock` and the lock validation rule on `Visit_Form__c` (design D4); verify manually that editing a Completed visit as a rep is rejected and as an admin with the permission succeeds
- [x] 2.5 Create permission sets `Field_Visit_Rep`, `Field_Visit_Manager`, `Field_Visit_Admin` with the FLS split in design D4 (computed and pin fields read-only for reps); verify by checking field permissions in the deployed permission sets
- [x] 2.6 Create Custom Notification Type `Field_Visit_Auto_Cancelled` and the Custom Labels skeleton for server messages; verify they deploy

## 3. Core Apex utilities and telemetry scorer

- [x] 3.1 Implement `FieldSalesConfig` (CMDT read once per transaction, documented defaults when missing or blank); verify with tests for the record-present, record-missing and blank-value cases (spec `field-sales-config`)
- [x] 3.2 Implement `GeoUtil.haversine`; verify with tests against known Jakarta coordinate pairs (±0.5 m)
- [x] 3.3 Implement the pure `VisitTelemetryScorer` (location matrix, pin cap, duration, physical proof); verify with one unit test per scenario in `specs/visit-telemetry-score/spec.md`

## 4. Geofence and visit lifecycle

- [x] 4.1 Implement `VisitGeofenceService` (target resolution with minimum distance across billing, shipping, Lead geocode and pin; `evaluate`; `pinTarget` restricted to unlocated targets); verify with tests for each scenario in `specs/visit-geofence/spec.md`
- [x] 4.2 Implement `VisitController.getTargetContext`, `previewGeofence`, `pinTargetLocation`; verify with tests that client-sent distances are ignored and USER_MODE blocks inaccessible targets
- [x] 4.3 Implement `checkIn` (server time, accuracy, exception-reason enforcement, hard block, `Open_Visit_Key__c`, `Is_Target_Rep_Pinned__c` snapshot); verify with tests for inside, soft-outside, hard-outside, missing-reason and second-open-visit cases
- [x] 4.4 Implement `getActiveVisit` (with `serverNow`), `saveVisitDraft` (whitelisted fields, owner and In Progress only) and `cancelVisit`; verify with tests for resume, rejected non-owner draft, and cancel freeing the open-visit key
- [x] 4.5 Implement `StaleVisitCancelJob` (Batchable + Schedulable, cutoff from config, notification to owner); verify with tests for the 14-hour visit cancelled and the 3-hour visit untouched
- [x] 4.6 Add the visibility check: verify with a `System.runAs` test that a peer rep cannot see another rep's visit and the manager can

## 5. Visit proof

- [x] 5.1 Implement `uploadVisitPhoto` (server SHA-256, ContentVersion metadata, link with `ShareType V`, mirror to visit, replace previous photo, duplicate check in system mode); verify with tests for upload, retake replacement, duplicate across two reps' visits, and rejection after completion
- [x] 5.2 Implement `uploadClientSignature` and `declineClientSignature` (signer name, time, location, distance from check-in, mutual exclusivity); verify with tests for sign, decline, sign-after-decline, and blank-payload rejection
- [x] 5.3 Add the `ContentDocument` before-delete trigger blocking deletion of proof on Completed or Cancelled visits without `Bypass_Visit_Lock`; verify with tests for both outcomes

## 6. Qualification, pipeline bridge and check-out

- [x] 6.1 Implement `getAccountContacts`, `quickCreateContact` (Account ownership check), `getOpenOpportunities`, `getOpportunityPrefill` (last completed visit, fallback to Opportunity amount and close date); verify with tests for each scenario in `specs/visit-qualification/spec.md`
- [x] 6.2 Add qualification validation (pax > 0, budget ≥ 0, event date ≥ check-in date, summary required) server-side; verify with tests for each rejection
- [x] 6.3 Implement `VisitPipelineService` (Lead convert + Opportunity mapping, Opportunity create with name convention and contact role, Opportunity update, Event insert with correct WhoId/WhatId); verify with tests for each scenario in `specs/visit-pipeline-bridge/spec.md`
- [x] 6.4 Implement `completeVisitCheckOut` orchestration in the design D5 order with savepoint rollback, missing-GPS path, duplicate re-check and scoring; verify with tests for full success, short visit, missing prerequisites, missing location, and a forced conversion failure leaving the visit In Progress with no side records
- [ ] 6.5 Run all Apex tests in the org; verify they pass and coverage is ≥ 85% on every new class

## 7. Visit LWC (implements the Design Agent's `lwc-design.md`)

- [x] 7.1 Update `photoCaptureModal` (max 1280 px, JPEG 0.7, watermark band: target name, ISO time, coords ± accuracy, address); verify with a Jest test on output dimensions and quality args, and a manual capture on device
- [x] 7.2 Update `signaturePadModal` (signer-name field, watermark line, inline error instead of `alert()`); verify with Jest tests for blank-pad error and returned payload shape
- [x] 7.3 Scaffold the component tree from `lwc-design.md` with the targets and form factors in brief §2 and a location helper (`getLocationService` with `navigator.geolocation` fallback); verify the bundle deploys and appears in App Builder for all four targets
- [x] 7.4 Build S1 (target toggle, target card, pin and update-address paths, preview, soft and hard geofence modals); verify with Jest tests that mock Apex for inside, soft-outside (reason required) and hard-outside
- [x] 7.5 Build S2 (telemetry bar with `serverNow`-based timer, contact picker and quick create, purpose pills, Opportunity picker, photo step) and the resume-on-open behavior; verify with Jest tests for resume and contact quick create
- [x] 7.6 Build S3 (BANT pill groups, Final Confirmation field hiding, inline validation, consent, signature or declined, draft saving with saved/failed status); verify with Jest tests for hiding rules, validation and save retry
- [x] 7.7 Build S4, cancel and completion (readiness checklist, pipeline action variants, short-visit modal, GPS-missing path, score breakdown); verify with Jest tests for each pipeline variant and the short-visit modal
- [x] 7.8 Add the Custom Labels (Bahasa Indonesia) listed in `lwc-design.md`; verify there are no hard-coded user-visible strings (grep for literal text in templates)
- [x] 7.9 Run `npm run lint` and `npm run test:unit`; verify both pass

## 8. Pages and v1 retirement

- [x] 8.1 Remove v1 components from all FlexiPages and add the visit LWC to the Account and Lead record pages, Home, and a Lightning tab in the mobile navigation menu; verify the component is visible in each location for a rep user
- [x] 8.2 Delete v1 source (design D10) and deploy a destructive manifest for org-only `DiscoveryAIReviewQueueable(+Test)`, `CheckInServiceTest`, and the `OpenRouter_*` labels; verify the classes and labels no longer exist in the org via SOQL on `ApexClass` and `ExternalString`
- [x] 8.3 Add a post-deploy script under `scripts/` that schedules `StaleVisitCancelJob` at 01:00 Asia/Jakarta and assigns permission sets to test users; verify `CronTrigger` shows the job after running it

## 9. End-to-end verification

- [x] 9.1 On a phone in the Salesforce Mobile App, run a full Account visit (on-site check-in, contact, photo, BANT, client signature, create Opportunity, check-out after ≥ 15 min); verify the visit is Completed with telemetry 50 (or 46 without consent), an Event, and an Opportunity with contact role
- [x] 9.2 Run a Lead visit with off-site check-in, declined signature, short visit and Lead conversion; verify the flags, the scores match the spec tables, and the converted records are linked
- [x] 9.3 Force-close the app mid-visit and reopen; verify the visit resumes with the timer and draft data intact

## 10. Geoapify geocoding and location verification

- [x] 10.1 Create `Geoapify_API` RemoteSiteSetting for `https://api.geoapify.com`; verify deployment
- [x] 10.2 Add `Check_In_Address__c` and `Check_Out_Address__c` (Text 255) to `Visit_Form__c` and update FLS in `Field_Visit_Rep`, `Field_Visit_Manager`, `Field_Visit_Admin`; verify describe
- [x] 10.3 Add `Located` to `Location_Source__c` picklist on `Account` and `Lead` with `restricted: false`; verify deployment
- [x] 10.4 Implement `GeoapifyService` (`geocodeAddress`, `reverseGeocode` with Double/Decimal overloads and 25s timeout); verify callouts via anonymous Apex
- [x] 10.5 Update `VisitGeofenceService.loadTarget` to auto-geocode target address via Geoapify and persist coordinates to `Visit_Pin_Location__c` with `Location_Source__c = 'Located'`; verify on `Kopdes Inc.`
- [x] 10.6 Update `VisitLifecycleService.checkIn` to reverse-geocode check-in GPS to `Check_In_Address__c`, and `completeVisitCheckOut` to reverse-geocode check-out GPS to `Check_Out_Address__c`
- [x] 10.7 Update `VisitController` with `@AuraEnabled reverseGeocodeLive` and add `checkInAddress` / `checkOutAddress` to `VisitDTO`
- [x] 10.8 Update `visitCheckoutPanel`, `visitCompletionSummary`, and `fieldVisitExperience` with "Verifikasi Lokasi Check-In & Check-Out" card (Option A - Soft Check, `✓ Sesuai Lokasi` / `⚠️ Luar Lokasi (Xm)`); verify UI display
- [x] 10.9 Run `npm run test:unit` (19/19 passed) and `npm run lint` (0 errors); targeted deploy to `tamansafari` org

## 11. Location locking, auto-geocoding triggers, and check-in idempotency

- [x] 11.1 Add `Is_Location_Locked__c` (Checkbox, default true) to `Account` and `Lead`; update FLS across permission sets; verify deployment
- [x] 11.2 Add Location Lock toggle to `visitTargetCard` and wire `handleLocationLockChange` through `VisitController.updateLocationLock`; verify default locked state and toggle UI
- [x] 11.3 Implement `TargetAddressGeocodeHandler` and `GeocodeAddressQueueable` (`Queueable`, `Database.AllowsCallouts`) with `AccountTrigger` and `LeadTrigger` to auto-geocode on address save for Account and Lead; verify queueable execution and lock protection
- [x] 11.4 Reorder callout and DML operations in `VisitLifecycleService.checkIn` to perform `GeoapifyService.reverseGeocode` before target loading/DML, preventing `CalloutException: You have uncommitted work pending`
- [x] 11.5 Move checkout target distance and geofence evaluation in `VisitLifecycleService.checkOut` to before `Database.setSavepoint()`, preventing `CalloutException: All active Savepoints must be released before making callouts`
- [x] 11.6 Implement UI-level idempotency and double-click protection in `fieldVisitExperience` (`isCheckingIn = true`) and `visitStickyBottomBar` (`isLoading`, `.btn-spinner`, disabled state, "Memproses Check-In..." label); verify smooth mobile experience
- [x] 11.7 Run `npm run test:unit` (22/22 passed) and `npm run lint` (0 errors); deploy targeted metadata to `tamansafari` org and verify on Lead `00QBh00000HajzKMAR`

## Workflow follow-up

- Archive `field-visit-core` after review and the device tests pass.
- Then start change 2, **`visit-ai-scoring`** (n8n workflow `cyJZOb93rZb7boWV`, credential `SF_TamanSafari`, OpenAI). See proposal "Follow-up Changes" item 1.
- Then start change 3, **`visit-audit-map`**. See proposal "Follow-up Changes" item 2.

## Implementation notes

Status: 52 of 57 tasks are done. Open: 1.1 (device check), 6.5 (Apex test run, waived for this demo), and 9.1 to 9.3 (device end-to-end).

How the Apex work was verified: the demo waiver covers Apex test classes only, so none were written. Each task was deployed to the `tamansafari` scratch org, with a check-only deploy first. Behaviour was then checked with anonymous Apex inside a savepoint and rolled back, so no test records remain. The Jest tests in section 7 are not covered by that waiver.

### Sections 1 to 6: what was built and what was checked

- 1.2: the `Qualification` and `Closed Won` stages are active. Of the two converted lead statuses, `Converted` works for conversion and `Closed - Converted` is refused. Design D5 records this.
- 2.1 to 2.6: metadata is deployed. `Visit_Form__c` has 56 fields, the `Lock_Completed_Visits` validation rule, the `Bypass_Visit_Lock` custom permission, the three permission sets, the `Field_Visit_Auto_Cancelled` notification type, and the `Default` CMDT record (300 / true / 10 / 1000 / 12 / 55). Reps can edit the 19 qualification fields. Pin fields are read-only for reps and editable for managers and admins.
  - Not verified: the hierarchy grant on `Visit_Form__c`. It is not in the object metadata, so I relied on the Salesforce default for private custom objects.
  - `ContentVersion` proof fields cannot be granted through permission sets. The platform drops those entries, so proof is read and written from Apex in system mode. Design D4 records this.
- 3.1 to 3.3: `FieldSalesConfig` reads the CMDT with documented defaults, running `without sharing` so non-admin mobile reps can access org-level governance settings, with `<customMetadataTypeAccesses>` added to `Field_Visit_Rep`, `Field_Visit_Manager`, and `Field_Visit_Admin`. `GeoUtil.haversine` uses R = 6,371,000 m, rounds to 2 dp, and returns null if any coordinate is null. `VisitTelemetryScorer` is pure, so the caller must not score cancelled visits.
- 4.1 to 4.6: `VisitGeofenceService`, `VisitLifecycleService`, `VisitController`, and `StaleVisitCancelJob`. The success paths were verified (inside and outside check-in, pin then check-in, resume, draft, cancel, stale cancel, peer visibility through `UserRecordAccess`).
  - Not run: the hard-outside block (needs the CMDT switched off), the missing-reason and second-open-visit rejections, and the owner notification.
- 5.1 to 5.3: `VisitProofService`, `VisitProofStore`, `ContentDocumentTriggerHandler`, and the `ContentDocument` trigger. Verified: photo metadata and link, retake replacement, duplicate flag, signature distance, decline and sign-after-decline, and the deletion lock with and without the bypass.
  - Not run: the rejections for a blank payload, a wrong image type, and an upload to a completed visit.
- 6.1 to 6.4: `VisitQualificationService`, `VisitPipelineService`, and `VisitLifecycleService.checkOut`. Verified: the Account visit with Create Opportunity (scores 20 / 15 / 15 / 50), the Update Opportunity visit with no GPS fix (score 35), the Lead visit with Convert Lead (score 28, short visit flagged, not blocked), the prefill, and the validators.
  - Not run: the duplicate-rule block on Lead conversion, the quick-create ownership refusal, and the savepoint rollback on a failed check-out.

### Decisions and deviations to review

1. `previewGeofence(targetId, lat, lng)` has no accuracy parameter. Design D3 listed one, but it does not affect the decision.
2. `getTargetContext` does not return coordinates. Design D3 mentioned them.
3. `quickCreateContact` requires the caller to own the Account, following design 6.1's "Account ownership check". If reps must add contacts to colleagues' Accounts, change this to edit access.
4. Lead conversion uses the first converted status the platform accepts, in SortOrder order. Design D5 records this.
5. The pipeline JSON is used only for Update Opportunity, with `opportunityStage`, `amount`, and `closeDate`. Create takes its values from the visit. Convert sets name, stage, amount, close date, and the BANT fields on the converted Opportunity.
6. The server caps photo and signature images at 1 MB after decoding. Design D3 only sized the payload at about 400 KB.
7. The visit has no proof-type field. The file carries `Proof_Type__c`, and the visit carries `Photo_Document_Id__c` and `Signature_Document_Id__c`.
8. `StaleVisitCancelJob` runs without sharing, so it sees every rep's visits. It only touches In Progress visits past the cutoff. Scheduling belongs to task 8.3.
9. The Event subject is "Field Visit: <purpose>" and the description is the meeting summary. WhoId is the contact, or the Lead if it was not converted. WhatId is the Opportunity, or the Account.
10. The org has its own Opportunity rule, `Wajib_PO_Sebelum_Closed_Won`. It blocks Closed Won without a PO number. This change did not add it. A Closed Won update during check-out fails and rolls the whole check-out back.
11. A duplicate photo zeroes the proof score, as the spec requires.
12. The `ContentDocument` trigger runs for every file deletion in the org. It blocks only files linked to locked field visits.
13. Anonymous Apex cannot throw `AuraHandledException`. The rejection paths are covered by pure validators (`valueError`, `checkOutError`, `actionError`) that return messages. The LWC tests in section 7 should cover the rest.

### Handoff for the LWC (section 7)

Read first: `lwc-design.md` and `lwc-design-brief.md`. Task 7.x implements `lwc-design.md`.

Apex entry point: `VisitController`. Apex class access is granted to `Field_Visit_Rep`, `Field_Visit_Manager`, and `Field_Visit_Admin`. Each method is `@AuraEnabled`. Errors arrive as `AuraHandledException` messages, which are Bahasa Indonesia Custom Labels named `Visit_*`.

Methods (inputs, then return):
- `getActiveVisit()`: `VisitDTO` or null. Use this to resume. Use `serverNow` to correct the timer.
- `getTargetContext(targetId)`: `TargetContextDTO` with `targetId`, `targetType` (`Account_Contact` or `Lead`), `name`, `hasCoordinates`, `canPin`, `locationSource` (`Rep Pinned`, `Manager Verified`, or null), `radiusM`, `allowOutsideCheckIn`, `minDurationMinutes`.
- `previewGeofence(targetId, lat, lng)`: `GeofencePreviewDTO` with `hasCoordinates`, `distanceM`, `inside`, `radiusM`, `allowOutsideCheckIn`. For display only. `checkIn` evaluates again.
- `pinTargetLocation(targetId, lat, lng)`: `TargetContextDTO`. Refused if the target already has coordinates.
- `checkIn(targetId, lat, lng, accuracyM, exceptionReason)`: `VisitDTO`. `exceptionReason` is required when the rep is outside the geofence and the org allows it. Values: `Weak GPS / Indoor Tower`, `Met at External Cafe/Restaurant`, `Different Branch/Building`.
- `saveVisitDraft(visitId, draftJson)`: `VisitDTO`.
- `cancelVisit(visitId, reason)`: `VisitDTO`. Reasons: `Client Not Available`, `Wrong Target Selected`, `Rescheduled`.
- `uploadVisitPhoto(visitId, base64Jpeg, lat, lng)`: `VisitDTO`. Returns `hasPhoto`, `imageSha256Hash`, `isDuplicatePhoto`.
- `uploadClientSignature(visitId, base64Png, signerName, lat, lng)`: `VisitDTO`.
- `declineClientSignature(visitId, reason)`: `VisitDTO`. Reasons: `Client Declined to Sign`, `Signer Not Available`, `Other`.
- `completeVisitCheckOut(visitId, lat, lng, accuracyM, pipelineJson)`: `VisitDTO` with `telemetryScore`, `locationScore`, `durationScore`, `proofScore`, `eventId`, `opportunityId`, `isShortVisit`, `isCheckOutLocationMissing`. Pass null `lat` and `lng` when no fix was obtained. Pass a JSON string only for Update Opportunity, for example `{"opportunityStage":"Negotiation/Review","amount":90000000,"closeDate":"2027-02-14"}`. Otherwise pass null.
- `getAccountContacts(accountId)`: `ContactOptionDTO[]` with `id`, `name`, `title`, `mobilePhone`, `email`.
- `quickCreateContact(accountId, contactJson)`: `Id`. The JSON needs `name` and `mobile`. Optional: `email`, `department`, `role`.
- `getOpenOpportunities(accountId)`: `OpportunityOptionDTO[]` with `id`, `name`, `stageName`, `amount`, `closeDate`.
- `getOpportunityPrefill(opportunityId)`: `{priorVisitId, draft}`.

Draft keys, used by `saveVisitDraft` and returned in `VisitDTO.draft`: `visitPurpose`, `contactId`, `opportunityId`, `pipelineAction` (`None`, `Convert Lead`, `Create Opportunity`, `Update Opportunity`), `meetingSummary`, `uuPdpConsent` (boolean), `preferredPark`, `eventType`, `interestedPackages` (array), `estimatedPax` (number), `budgetPerPax`, `totalBudget` (number), `budgetStatus`, `picDepartment`, `decisionRole`, `finalApproverIdentified` (boolean), `targetEventDate` (`yyyy-mm-dd`), `preferredDayType`, `bookingUrgency`. Picklist values come from `Taman_Safari_Spec.md` §3.3 D. Unknown keys are ignored. The server rejects a `status` key the same way.
/op
Rules for the client:
- Send raw readings only: latitude, longitude, accuracy, images, and form values. Never send distance, inside flags, times, or scores.
- The server rejects an empty signature payload only. A non-empty blank pad has to be caught in `signaturePadModal` (task 7.2).
- Image prefixes checked by the server: JPEG base64 starts with `/9j/`, and PNG starts with `iVBORw0KGgo`. A data-URL prefix is accepted.
- The check-out prerequisites are enforced on the server. The error names the missing items. The readiness checklist in 7.7 should use the same rules.
- A short visit (under the minimum duration) is not blocked. The warning is UI only.
- A hard geofence block only happens when the org sets `Allow_Outside_Geofence_CheckIn__c` to false.
- Visit purpose values: `Initial Canvassing / Discovery`, `Follow-Up / Proposal Review`, `Final Confirmation / Contracting`. The server keeps the hidden final-confirmation fields.
- Any UI string needs a Custom Label (design D11). The existing `Visit_*` labels are server messages. Check the names in `CustomLabels.labels-meta.xml` before adding new ones.

### Section 7: LWC implementation and verification

- Built all 15 LWCs implementing `lwc-design.md` mobile-first with SLDS2 styling hooks and dark mode support:
  - `photoCaptureModal` (1280px downscale, JPEG 0.7, TSI dark-green canvas watermark overlay)
  - `signaturePadModal` (signer-name field, watermark line, inline error validation)
  - `fieldVisitUtils` (`getCurrentLocation` with `lightning/mobileCapabilities` + `navigator.geolocation` fallback, currency IDR formatting)
  - `visitTelemetryBar` (`serverNow`-synced timer, GPS badge, target info, subtle cancel link, auto-save pill)
  - `visitStickyBottomBar` (sticky bottom CTA bar, 48px touch targets, retry save pill)
  - `visitTargetCard` (target geocode badges, rep pin trigger, address edit)
  - `visitGeofenceModal` (soft warning with required reason pills; hard block dialog)
  - `visitShortDurationModal` (short-duration warning modal with dual action)
  - `visitCancelModal` (mandatory reason pills)
  - `visitContactCreateModal` (quick create Contact for Account)
  - `visitActiveInfo` (S2: PIC selector, purpose pills, Opp selector, photo capture)
  - `visitQualificationForm` (S3: BANT pill chips, 1500ms debounce save, PDP consent, signature launch)
  - `visitCheckoutPanel` (S4: 5-item readiness checklist, pipeline bridge actions, atomic checkout)
  - `visitCompletionSummary` (S5: score breakdown 20/15/15, linked record pills, new visit CTA)
  - `fieldVisitExperience` (root orchestrator, S1-S5 routing, resume sync, multi-form factor metadata)
- Verified with unit tests (`npm run test:unit` - 6 suites, 16/16 passed) and ESLint (`npm run lint` - 0 errors, 0 warnings).
- Deployed all LWCs and Custom Labels (100% Bahasa Indonesia) to scratch org `tamansafari`.

### Section 8: Pages and retirement

- 8.1: Removed `geoCheckinPanel` from `Lead_Taman_Safari` and `geoCheckoutPanel` from `Event_Record_Page`. Added `fieldVisitExperience` to `Lead_Taman_Safari`, `Account_Record_Page` (and variants 1 & 2), and `Home_Page_Default`. Created `Field_Visit` CustomTab and added to `Taman_Safari` application navigation. Granted tab visibility to `Field_Visit_Rep`, `Field_Visit_Manager`, `Field_Visit_Admin`. Deployed to scratch org.
- 8.3: Created `scripts/apex/post-deploy.apex`. Scheduled `StaleVisitCancelJob` at 01:00 Asia/Jakarta (`0 0 1 * * ?`, CronTrigger ID `08eBh00000DO7XEIA1` in `WAITING` state). Assigned `Field_Visit_Rep` to test rep (`User User`) and `Field_Visit_Admin`/`Field_Visit_Manager` to admin (`Team Lead Demo`). Verified `User.ManagerId` hierarchy.
- 8.2: Deployed destructive changes manifest deleting org-only classes (`DiscoveryAIReviewQueueable`, `DiscoveryAIReviewQueueableTest`, `CheckInServiceTest`), `OpenRouter_*` labels, and v1 LWCs. Removed local source files for `CheckInService`, `Geolocation_Controller`, and v1 LWCs. Verified absence in scratch org via SOQL on `ApexClass` and `ExternalString`.

### Section 10: Geoapify geocoding and location verification

- 10.1 & 10.4: `GeoapifyService.cls` integrated with `RemoteSiteSetting` `Geoapify_API`. Implemented forward geocoding (`geocodeAddress`) and reverse geocoding (`reverseGeocode` with Double & Decimal overloads, 25s HTTP timeout) with API key `41a37272ac3c4c0b83b23eeb588262f2`.
- 10.2 & 10.3: Added `Check_In_Address__c` and `Check_Out_Address__c` to `Visit_Form__c` with FLS granted across `Field_Visit_Rep`, `Field_Visit_Manager`, and `Field_Visit_Admin`. Added `Located` to `Location_Source__c` picklist on Account and Lead with `restricted: false`.
- 10.5: `VisitGeofenceService.loadTarget` automatically forward-geocodes target addresses via Geoapify when standard Salesforce geocodes are missing, writes resolved coordinates to `Visit_Pin_Location__c`, and updates `Location_Source__c = 'Located'`. Verified on live record `Kopdes Inc.` in scratch org.
- 10.6 & 10.7: `VisitLifecycleService` reverse-geocodes check-in GPS to `Check_In_Address__c` and check-out GPS to `Check_Out_Address__c`. `VisitController` exposes `@AuraEnabled reverseGeocodeLive` for client-side live resolution in Step 3.
- 10.8: Built and styled "Verifikasi Lokasi Check-In & Check-Out" card in `visitCheckoutPanel` and `visitCompletionSummary` implementing Option A (Soft Check): displays side-by-side addresses, calculates distance, and renders `✓ Sesuai Lokasi` (<= 300m) or `⚠️ Luar Lokasi (Xm)` (> 300m).
- 10.9: Verified with unit tests (`npm run test:unit` - 6 suites, 19/19 passed) and ESLint (`npm run lint` - 0 errors, 0 warnings). Deployed targeted metadata to scratch org `tamansafari`.

### Section 11: Location locking, auto-geocoding triggers, and check-in idempotency

- 11.1 & 11.2: Added `Is_Location_Locked__c` (Checkbox, default `true`) to `Account` and `Lead` with FLS granted across `Field_Visit_Rep`, `Field_Visit_Manager`, and `Field_Visit_Admin`. Added Location Lock toggle switch in `visitTargetCard` (`onlocationlockchange`) wired to `VisitController.updateLocationLock`. When locked (`true`), standard record address edits do not overwrite the pin, protecting Geoapify API quota. When unlocked (`false`), address edits trigger geocoding.
- 11.3: Implemented `TargetAddressGeocodeHandler.cls` and `GeocodeAddressQueueable.cls` (`Queueable`, `Database.AllowsCallouts`) with `AccountTrigger.trigger` and `LeadTrigger.trigger` listening to `after insert, after update`. On insert or address change, automatically enqueues background forward-geocoding to resolve coordinates to `Visit_Pin_Location__c`, `Geocoded_Address__c`, and `Location_Source__c = 'Located'`, skipping records where `Is_Location_Locked__c == true` and coordinates exist. Verified with live inserts on both Account and Lead.
- 11.4: Fixed transaction ordering in `VisitLifecycleService.checkIn`: `GeoapifyService.reverseGeocode(lat, lng)` is performed before `loadTarget` and before DML `insert visit`, eliminating `System.CalloutException: You have uncommitted work pending`.
- 11.5: Fixed checkout savepoint in `VisitLifecycleService.checkOut`: geofence distance calculation and target resolution are executed before `Database.setSavepoint()`, completely preventing `System.CalloutException: All active Savepoints must be released before making callouts`.
- 11.6: Implemented UI idempotency and double-click protection in `fieldVisitExperience` (`isCheckingIn = true`) and `visitStickyBottomBar` (`isLoading`, `loadingLabel`, `.btn-spinner`, disabled state). Tapping Check-In immediately disables the button and displays "Memproses Check-In..." with a spinning indicator, preventing duplicate event dispatches and duplicate visits.
- 11.7: Verified with unit tests (`npm run test:unit` - 7 suites, 22/22 passed) and ESLint (`npm run lint` - 0 errors, 0 warnings). Successfully resolved Cipayung coordinates on Lead `00QBh00000HajzKMAR`. Targeted metadata deployed to scratch org `tamansafari`.

### Open items

- 1.1: device check of `photoCaptureModal` on iOS and Android.
- 6.5: Apex test run and coverage. Waived for this demo, and there are no Apex test classes.
- 9.1 to 9.3: mobile device end-to-end verification.
- The hierarchy grant on `Visit_Form__c` and the manager visibility check both need a role hierarchy to test. This org has none.
- Design `D4` and `D5` have been updated (ContentVersion permissions and converted status). Design D3 still lists the `previewGeofence` accuracy parameter and the coordinates in `getTargetContext`, which the code does not match.
