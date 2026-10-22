# Handoff: Change 3 `visit-audit-map`

You are picking up a Salesforce DX project (org alias `tamansafari`, a scratch org) mid-programme. Changes 1 and 2 are built, verified and archived. Your job is to **propose and design change 3**, the manager audit map, using OpenSpec. Do not implement it yet unless the user asks.

## Start here

1. Read, in this order:
   - `Taman_Safari_Spec.md` §6 "Manager Visit Audit Map LWC Specification". This is the original brief, and parts of it are outdated (see "Spec drift" below).
   - `openspec/changes/archive/2026-10-21-field-visit-core/proposal.md`, "Follow-up Changes" item 2. This is the agreed scope.
   - The main specs in `openspec/specs/`. There are 9 capabilities, most relevant `visit-proof`, `visit-geofence`, `visit-telemetry-score` and `visit-verification-routing`.
   - `openspec/changes/archive/2026-10-21-field-visit-core/design.md` sections D1, D4 and D8, and `openspec/changes/archive/2026-10-21-visit-ai-scoring/design.md` sections D13 and the Implementation Notes.
   - Both `production-notes.md` files in the archive. They list known demo shortcuts and production gaps.
2. Ask the user the open questions below, using AskUserQuestion with a recommended option first.
3. Run `/openspec-propose visit-audit-map`.
   - Change 1 split the design: `design.md` held the technical design (Apex, data, security), and `lwc-design-brief.md` was a brief for the user's **Design Agent**, which designed the LWC UI.
   - The user will likely want the same split for this change, which is mostly UI. Confirm that before writing the artifacts.
   - Use `archive/2026-10-21-field-visit-core/lwc-design-brief.md` and the `lwc-design.md` that came back as the format reference.
4. Validate with `openspec validate visit-audit-map --strict`.
   - Delta specs for new capabilities start with `## Purpose`.
   - Requirements use SHALL, scenarios use `####`, and each requirement description stays at 500 characters or fewer.

## Agreed scope

From the change 1 proposal:
- A `visitAuditMap` LWC on the `Visit_Form__c` record page.
- Pins for the target, check-in, check-out and photo locations.
- Alert badges for fraud, short visits and off-site check-ins.
- Past client signatures from the same contact, shown side by side.

The change 2 follow-up adds: show the verification tier, the fraud flag reasons and the AI audit summary next to the map.

## Spec drift: the original §6 vs. what is built

| Original §6 says | Reality |
|---|---|
| `Photo_Location_EXIF__c`, `Photo_Taken_Date_EXIF__c` | No EXIF. Photos come from a live camera (`photoCaptureModal`). Use `Photo_Location__c` and `Photo_Captured_At__c` on `Visit_Form__c`. The ContentVersion copies are `Captured_Location__c` and `Captured_At__c`. |
| `Is_Old_Photo__c` badge | This field does not exist; live capture makes it moot. Badges available: `Is_Duplicate_Photo__c`, `Is_Outside_Geofence__c`, `Is_Short_Visit__c`, `Is_Check_Out_Location_Missing__c`, `AI_Injection_Suspected__c`, plus `Fraud_Flag_Reasons__c` and `Visit_Verification_Tier__c`. |
| Up to 4 markers | A 5th pin exists: `Signature_Location__c`, the client signature, with `Signature_Captured_At__c`, `Signature_Distance_From_Check_In_Meters__c` and `Signed_By_Name__c`. Decide whether to show it. |
| Target coords from Account, Contact or Lead | Coords are `Visit_Pin_Location__c` plus `Location_Source__c` on **Account** and **Lead** only. Contact has none. The visit points to `Account__c` / `Lead__c` / `Contact__c` and holds `Target_Type__c`. Check how `VisitGeofenceService.loadTarget` resolves the target, and reuse that logic. |
| SHA-256 status in the photo description | `Image_SHA256_Hash__c` sits on the visit and on the ContentVersion. "Verified" in practice means `Is_Duplicate_Photo__c = false`. |

Other useful fields:
- Check-in and check-out: `Check_In_Distance_Meters__c`, `Check_In_Accuracy_Meters__c`, `Check_In_Address__c`, the check-out equivalents, and `Check_Out_From_Check_In_Meters__c`.
- Duration and status: `Visit_Duration_Minutes__c`, `Geofence_Exception_Reason__c`, `Is_Target_Rep_Pinned__c`.
- Proof files: `Photo_Document_Id__c` and `Signature_Document_Id__c`.

## Facts the design must respect

- **Visibility (change 2, D13).** Reps must **not** see the tier, the fraud flag reasons, the AI audit summary or the investigation status. They can see only the scores. The map's flag and verification panel must respect field-level security, or be manager-only.
- **The org hides fields the user can't see, even from Apex.**
  - A SOQL query fails with `No such column` when the running user has no FLS on a field, so Apex needs `WITH SYSTEM_MODE` to read such fields.
  - If you query in system mode, the controller must apply its own visibility rules. Don't leak manager-only fields to reps.
  - See memory `tamansafari-org-deploy-gotchas.md`.
- **ContentVersion proof fields can't be granted through permission sets in this org**, because the platform silently drops them. Apex reads them in system mode (change 1, D4).
- **Past signatures from the same contact** may belong to other reps' visits. `Visit_Form__c` sharing is Private, so a manager may not have access to those visits or files.
  - Decide whether to use system-mode reads limited to the signature image and its date, or to limit the view to visits the user can already see.
  - The file links use `ShareType V` and `Visibility AllUsers`, so file access follows visit sharing.
- **There is no `Visit_Form__c` Lightning record page (FlexiPage) yet.** The object uses only the page layout `Visit_Form__c-Visit Form Layout`. Change 3 must create the record page and assign it, keeping the layout's "AI Score" and "Verification" sections and the `Retry_AI_Scoring` quick action.
- **Completed visits are locked by a trigger** (`VisitFormTriggerHandler` with `VisitLock`). The map is read-only, so it should never write.
- **Maps.** Check that `lightning-map` meets the needs: marker limit, custom marker colours, behaviour in the Salesforce mobile app. Managers may audit on a phone.
  - `GeoapifyService` exists for geocoding.
  - Its API key is **hard-coded in source**. That is a known issue to be rotated and moved to a Named Credential, and is listed in the production notes. Never copy the key anywhere.
- **Existing LWCs to reuse or match:**
  - `fieldVisitUtils` (shared helpers)
  - `visitTelemetryBar`, `visitTargetCard`, `visitCompletionSummary`
  - `retryAiScoring`
  - `photoCaptureModal` and `signaturePadModal`, used for capture only
- **Permission sets:** `Field_Visit_Rep`, `Field_Visit_Manager`, `Field_Visit_Admin` and `Field_Visit_AI_Integration`. Custom permissions: `Bypass_Visit_Lock` and `Review_Visit_Investigation`.
- **UI copy is Bahasa Indonesia, held in Custom Labels.**

## Open questions to ask the user

1. **Who sees the map?** Recommended: managers and admins see everything; reps see the map pins only, without flags or the verification panel. Alternative: managers and admins only.
2. **Past signatures:** what is the cross-rep visibility rule, and how many to show? Recommended: the last 3–5 signatures for the same Contact, read in system mode, showing image, date and signer name only.
3. **Show the signature location as a 5th pin?** Recommended: yes.
4. **Same Design Agent split as change 1?** That means a `design.md` plus a `lwc-design-brief.md`.
5. Should the investigation actions (`Excused / Valid`, `Rejected / Fake Visit`) live in the map component, or stay on the standard layout? Recommended: stay on the layout, keeping the map read-only.

## Working rules

- **Demo mode: no Apex test classes** (`*Test.cls`). Verify with `sf project deploy start --dry-run` and anonymous Apex. See memory `demo-skip-apex-tests.md`. List the tests as production items in `production-notes.md`.
- Run `sf data query` from PowerShell. Don't trust the sf exit code; read the `--json` output.
- **Never print or commit secrets:** the webhook secret, the Geoapify key, session ids.
- **Don't redeploy** the External Credential `N8N_Webhook`, which would wipe its principal secret, or the Named Credential `N8N_Visit_Scoring`.
- Manager alert emails go to a real inbox (Team Lead Demo). Avoid creating flagged test visits unnecessarily.
- Ask the user before archiving any change.

## Test data in the org

| Visit | Id | What it shows |
|---|---|---|
| VF-000059 | `a03Bh00000KniFiIAJ` | Off-site and short; Flagged; scored 41; owner has no manager |
| VF-000065 | `a03Bh00000KnkKlIAJ` | Done in the UI by Sales User; off-site, 1 minute; Flagged; scored 28; manager alert sent |
| VF-000066 | `a03Bh00000Ko2r9IAB` | On-site, 40 minutes; Verified, 93 |
| VF-000067 | `a03Bh00000KnwcbIAB` | On-site, 35 minutes; Verified, 89, after a Failed → Retry run |

Users:
- Team Lead Demo (`005Bh000006MpN0IAK`) is an admin with no manager.
- Sales User (`testsales@tsi.com`, `005Bh000006LFYbIAO`) reports to Team Lead Demo.

Use VF-000065 to check what a manager sees and what a rep sees.

## After change 3

There is no planned change 4. The open production items are in the two archived `production-notes.md` files:
- Apex tests
- JWT integration user
- UU PDP legal sign-off
- Rotating the Geoapify key
- `Manager_Alerted_At__c` being stamped when the rep has no manager
- The least-privilege login test (change 2 task 6.2)
