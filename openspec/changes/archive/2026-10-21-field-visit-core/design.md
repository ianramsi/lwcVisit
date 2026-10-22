# Design

> Scope of this document: data model, Apex, security, and the LWC ↔ Apex contract.
> The LWC's UX, layout, and visual design are delegated to the Design Agent via
> [`lwc-design-brief.md`](./lwc-design-brief.md). Motivation: see `proposal.md`; behavior: see `specs/`.

## Context

- v1 (in repo + org) stores visits on `Event` with custom fields, trusts client-sent `distanceM`/`inside`, hard-blocks short visits, and calls OpenRouter from `DiscoveryAIReviewQueueable` with the API key in a Custom Label. Target location is a custom `Checkin_Geo__c` on the parent, settable by the rep at any time.
- Target org for the POC: scratch org `tamansafari` (Developer edition, API 68.0, 4 users, 1 v1 Event). No `Visit_Form__c`, `Project__c`, or Einstein features.
- Reused assets: `photoCaptureModal` (live `getUserMedia` + canvas watermark), `signaturePadModal` (canvas pad), `geoapifyController.getAddress` (reverse geocoding, key in Custom Label `GeoLocation_API_Key`).
- Platform constraints: custom objects cannot have a lookup to `Event`; `ContentDocument` has no custom fields; Aura/Apex request payloads must stay well below the 6 MB heap; validation rules run even when Apex writes in system mode.

## Goals / Non-Goals

**Goals:**
- Server is the only authority for time, distance, geofence status, duplicates, and scores.
- Reps can write only their own draft qualification data; everything computed is read-only to them.
- Check-out is one atomic transaction (savepoint + rollback).
- Telemetry scoring is a pure, table-testable function.
- Leave clean seams for change 2 (AI scoring via n8n, routing) and change 3 (audit map).

**Non-Goals:**
- AI scoring, `Total_Visit_Score__c`, verification tier, investigation status, manager routing (change 2).
- `visitAuditMap` (change 3).
- Offline check-in/out. The LWC requires connectivity for every server call.
- Moving the Geoapify key to a Named Credential (tracked as a risk; candidate for change 2).
- Deleting v1's custom fields on `Event` (left in place; harmless, removed in a later cleanup).

## Decisions

### D1. Data model

**`Field_Sales_Config__mdt`** (one record `Default`): `Max_Geofence_Radius_Meters__c` (300), `Allow_Outside_Geofence_CheckIn__c` (true), `Min_Visit_Duration_Minutes__c` (10), `Drive_By_Distance_Meters__c` (1000), `Stale_Visit_Hours__c` (12), `AI_Alert_Score_Threshold__c` (55). Custom Metadata over a Hierarchy Custom Setting: deployable with source, no per-user override needed, protected from rep edits.

**`Visit_Form__c`** (OWD Private, grant via hierarchies; Name = auto-number `VF-{000000}`). Field groups from `Taman_Safari_Spec.md` §3.3 A–D with these deltas:

| Group | Added / changed vs. original spec |
|---|---|
| Lifecycle | `Cancellation_Reason__c` (picklist: Client Not Available, Wrong Target Selected, Rescheduled, Auto-Cancelled (Stale)); `Open_Visit_Key__c` (Text 18, **Unique**, = OwnerId while In Progress, else null); `Event_Id__c` (Text 18, no lookup to Event possible); `Pipeline_Action__c` (picklist: None, Convert Lead, Create Opportunity, Update Opportunity) |
| Telemetry | `Check_In_Accuracy_Meters__c`, `Check_Out_Accuracy_Meters__c`, `Check_Out_From_Check_In_Meters__c`, `Is_Check_Out_Location_Missing__c`, `Is_Target_Rep_Pinned__c` (snapshot at check-in) |
| Photo | `Photo_Captured_At__c`, `Photo_Location__c` (replace the EXIF fields); `Image_SHA256_Hash__c` (Text 64, **External ID** for indexing); `Is_Duplicate_Photo__c`; `Photo_Document_Id__c` (Text 18). `Is_Old_Photo__c` dropped |
| Signature | `Signed_By_Name__c`, `Signature_Captured_At__c`, `Signature_Location__c`, `Signature_Distance_From_Check_In_Meters__c`, `Signature_Declined_Reason__c` (picklist), `Signature_Document_Id__c` |
| Score | `Location_Score__c`, `Duration_Score__c`, `Proof_Score__c`, `Telemetry_Score__c` (all Number 3,0). §3.3E AI/tier fields deferred to change 2 |

**`ContentVersion`**: `Proof_Type__c` (Photo, Signature), `Captured_At__c`, `Captured_Location__c` (Geolocation), `Image_SHA256_Hash__c`.

**`Account` and `Lead`**: `Visit_Pin_Location__c` (Geolocation), `Location_Source__c` (picklist: Rep Pinned, Manager Verified). Pins live in a custom field rather than the standard geocode fields because Data Integration Rules can overwrite standard geocodes when the address changes.

**`Opportunity`**: `Interested_Packages__c` (MSP), `Estimated_Pax__c`, `Preferred_Park_Location__c`, `Event_Type__c`. Name convention: `<Account> - <Event Type> - <Park> - <MMM yyyy of Target Event Date>`.

Alternative considered: keep visits on `Event`. Rejected in exploration: no multi-select picklists in activity reporting, activity field limits, and Event sharing follows the related record rather than the rep hierarchy.

### D2. Apex structure

```
VisitController (@AuraEnabled, with sharing; thin: auth, DTO mapping, AuraHandledException)
   |
   +-- FieldSalesConfig        reads CMDT once per transaction, falls back to defaults
   +-- GeoUtil                 haversine(lat1,lng1,lat2,lng2) -> meters (Decimal, 2 dp)
   +-- VisitGeofenceService    resolveTarget, evaluate(target, lat, lng), pinTarget
   +-- VisitLifecycleService   checkIn, getActiveVisit, saveDraft, cancel, checkOut (orchestrator)
   +-- VisitProofService       uploadPhoto, uploadSignature, declineSignature, duplicate check
   +-- VisitPipelineService    convertLead, createOpportunity, updateOpportunity, logEvent
   +-- VisitTelemetryScorer    pure: score(VisitScoreInput) -> VisitScoreResult (no SOQL/DML)
StaleVisitCancelJob (Schedulable + Database.Batchable)
VisitFormTriggerHandler / ContentDocumentTriggerHandler
```

`VisitTelemetryScorer` takes a plain input object so every scenario in `specs/visit-telemetry-score` becomes a unit test without DML. Change 2 adds an `IVisitAIScorer` beside it.

### D3. LWC ↔ Apex contract

The client sends **raw readings only** (lat, lng, accuracy, images, form values). It never sends distances, flags, times, or scores.

| Method | Input | Output / effect |
|---|---|---|
| `getActiveVisit()` | — | `VisitDTO` of the caller's In Progress visit or null, plus `serverNow` (client derives clock offset for the timer) |
| `getTargetContext(targetId)` | Account or Lead Id | name, type, resolved coordinates, location source, has-coordinates flag, config (radius, allowOutside, minDuration) |
| `previewGeofence(targetId, lat, lng, acc)` | raw reading | server distance, inside flag, allowOutside. UX only; check-in re-evaluates |
| `pinTargetLocation(targetId, lat, lng)` | raw reading | sets pin + `Rep Pinned`; rejects if target already located |
| `checkIn(targetId, lat, lng, acc, exceptionReason)` | | creates visit; returns `VisitDTO` |
| `saveVisitDraft(visitId, draftJson)` | whitelisted qualification fields | updates visit; rejects unless caller owns it and it is In Progress |
| `getAccountContacts(accountId)`, `quickCreateContact(accountId, contactJson)` | | Contact list / new Contact Id |
| `getOpenOpportunities(accountId)`, `getOpportunityPrefill(oppId)` | | lists + prefill values per `visit-qualification` |
| `uploadVisitPhoto(visitId, base64Jpeg, lat, lng)` | ≤ ~400 KB JPEG | replaces prior photo; returns hash + duplicate flag |
| `uploadClientSignature(visitId, base64Png, signerName, lat, lng)` | | stores signature, clears declined reason |
| `declineClientSignature(visitId, reason)` | | sets reason, removes any signature |
| `cancelVisit(visitId, reason)` | | Cancelled |
| `completeVisitCheckOut(visitId, lat, lng, acc, pipelineJson)` | lat/lng nullable (GPS missing) | runs D5; returns final `VisitDTO` with scores |

Payload sizing: 1280 px JPEG at quality 0.7 is typically 150–400 KB, ~0.5 MB as base64, well under the Aura request limit and the 6 MB heap.

### D4. Security model

- Classes are `with sharing`. Queries on user-supplied Ids (target, Contact, Opportunity) run `WITH USER_MODE`, so a rep can't reach records they can't see.
- Computed fields (telemetry, scores, `Status__c`, `Open_Visit_Key__c`) are **read-only FLS** for reps. Apex writes them with `AccessLevel.SYSTEM_MODE` after it has validated ownership and state.
- **Proof metadata on `ContentVersion`** (`Proof_Type__c`, `Captured_At__c`, `Captured_Location__c`, `Image_SHA256_Hash__c`) cannot be granted through permission sets in this org: the platform silently drops both the object and the field permissions. Reps therefore have no FLS on these fields. Apex reads and writes them with `AccessLevel.SYSTEM_MODE`, as section 5 (task 5.1) requires. Found while deploying section 2 (task 2.5).
- Duplicate-hash lookup runs in **system mode**, because it must see other reps' visits. It returns only a boolean.
- Lock after completion: validation rule on `Visit_Form__c` rejects edits when `PRIORVALUE(Status__c)` is Completed or Cancelled, unless the user has custom permission `Bypass_Visit_Lock` (admins; change 2's integration user).
- Proof deletion: a `ContentDocument` before-delete trigger blocks deleting a file linked to a Completed or Cancelled visit without `Bypass_Visit_Lock`.
- Rep pinning goes only through `pinTargetLocation` (system-mode write of `Visit_Pin_Location__c` / `Location_Source__c`, which are read-only FLS for reps). Managers edit those fields on the record page via the `Field_Visit_Manager` permission set.
- Permission sets: `Field_Visit_Rep`, `Field_Visit_Manager`, `Field_Visit_Admin` (includes `Bypass_Visit_Lock`).

### D5. Check-out transaction order

```
Savepoint sp
 1. SELECT visit FOR UPDATE; assert owner, In Progress, prerequisites (spec: field-visit-lifecycle)
 2. now = System.now(); duration, short flag; check-out distances (or missing-location flag)
 3. re-run duplicate-hash check (another visit may have uploaded the same image since)
 4. pipeline: Lead convert (gets Account/Contact/Opp)  |  Opp insert + OCR  |  Opp update
 5. Event insert (after convert, so WhoId/WhatId point at the new Contact/Opp)
 6. VisitTelemetryScorer.score(...)
 7. update visit: Completed, Open_Visit_Key__c = null, Event_Id__c, scores
catch -> Database.rollback(sp); throw AuraHandledException(user-readable message)
```
Lead conversion uses the first `LeadStatus` with `IsConverted = true` that the platform accepts, in `SortOrder`. In the `tamansafari` org, `Closed - Converted` is refused for the Lead record type with `INVALID_STATUS`, so the first accepted status is `Converted`. The conversion's Opportunity is then updated with the D1 name and BANT mapping. No callouts happen in this transaction; reverse geocoding happens client-side before capture, via `geoapifyController.getAddress`.

### D6. One open visit, race-safe

`Open_Visit_Key__c` is unique and is set to `OwnerId` on check-in. A double-tap or two devices produce a `DUPLICATE_VALUE` on the second insert, which maps to "you already have an open visit". Cancel, complete, and the stale job clear it. Alternative considered: SOQL pre-check only, rejected because it isn't atomic.

### D7. Geofence evaluation lives only on the server

The LWC never computes Haversine. It calls `previewGeofence` to show the exact distance the server will use, which avoids a mismatch between "inside" on the device and "outside" on the server. `checkIn` re-evaluates from the raw reading and enforces the exception reason. Location acquisition: `getLocationService()` from `lightning/mobileCapabilities` when available, otherwise `navigator.geolocation.getCurrentPosition` with `enableHighAccuracy`.

### D8. Proof capture

- `photoCaptureModal` changes: output max width 1280 px, JPEG quality 0.7, watermark band = target name | ISO timestamp | lat,lng (±acc) | address. Still live-camera only.
- `signaturePadModal` changes: signer-name input (prefilled), watermark line drawn before export, replace `alert()` with inline error, return PNG.
- Server computes `Crypto.generateDigest('SHA-256', blob)` on the stored bytes. Client-side hashing is not trusted and not needed.
- Photo replace: the previous photo `ContentDocument` is deleted while the visit is In Progress (allowed by the trigger).
- `ContentDocumentLink`: `ShareType = 'V'`, `Visibility = 'AllUsers'`, linked to the visit, so access follows the visit's sharing.

### D9. Stale visits

`StaleVisitCancelJob` is scheduled daily at 01:00 Asia/Jakarta. It cancels In Progress visits older than `Stale_Visit_Hours__c`, clears `Open_Visit_Key__c`, and sends Custom Notification `Field_Visit_Auto_Cancelled` to the owner. It runs as the scheduling admin, so it has `Bypass_Visit_Lock`.

### D10. Retiring v1

Source deletes: `geoCheckinPanel`, `geoCheckoutPanel`, `geoCheckinHistory`, `salesforceCheckinMaps`, `salesforceCheckoutMaps`, `checkOutLocation`, `CheckInService`, `Geolocation_Controller`. Destructive manifest for org-only `DiscoveryAIReviewQueueable(+Test)`, `CheckInServiceTest`, Custom Labels `OpenRouter_API_Key`, `OpenRouter_Model`. Remove v1 components from any FlexiPages before the destructive deploy. `geoapifyController` stays (`getAddress`); its unused `getRoute` stays untouched.

### D11. UI copy

UI strings are Custom Labels, authored in Bahasa Indonesia, to match v1 and the reps' language. That leaves room for an English translation later.

## Risks / Trade-offs

- [`getUserMedia` inside the Salesforce Mobile App behaves differently on iOS (WKWebView) and Android] → Verify early on real devices (task 1.x). The fallback is a documented error, not a file picker (spec: live capture only).
- [GPS spoofing via mock-location apps] → Not preventable in a web container. Accuracy is recorded, change 3's map makes anomalies visible, and the signature plus photo raise the cost of faking.
- [Indonesian geocoding is often street- or district-level, causing false "outside" results] → Exception reasons and the 12-point path. Admins can tune the radius. Managers can verify rep pins.
- [Rep pins at the wrong place the first time] → Pin is capped at 12 points until a manager verifies it, and only managers can move it.
- [Lead conversion blocked by duplicate or validation rules] → Atomic rollback with the rule's message shown. The rep can uncheck conversion and retry.
- [`Qualification` stage missing in the production stage picklist] → Deploy check; stage name read from a constant used by one method, easy to change.
- [Geoapify API key in a Custom Label is readable by all users] → Out of scope here; recommend a Named Credential in change 2 alongside the n8n credential.
- [Validation-rule lock also blocks legitimate admin fixes] → `Bypass_Visit_Lock` custom permission.
- [Event custom fields from v1 linger] → Harmless. Listed for a later cleanup.

## Migration Plan

1. Deploy metadata: CMDT + record, objects/fields, custom permission, permission sets, notification type, labels.
2. Deploy Apex + triggers + tests (≥ 85% coverage on new classes); then LWC.
3. Update FlexiPages: remove v1 components; add the new visit LWC to Account/Lead record pages, Home, and a Lightning tab in the mobile navigation.
4. Destructive deploy for v1 (D10).
5. Post-deploy script: schedule `StaleVisitCancelJob`; assign permission sets; verify `User.ManagerId` on test users.
6. Rollback: v1 is in source history. Redeploy the v1 components and remove the new LWC from pages. No data migration in either direction (1 test Event).

## Open Questions

- Exact text of the UU PDP consent statement (needs Taman Safari legal). A placeholder label ships first.
- Whether managers also want a "verify pin" quick action rather than editing the field. Cosmetic; doesn't change the specs.
