# Tasks

> Demo mode, as in `field-visit-core`: no Apex test classes. "Verify" means a check-only deploy (`sf project deploy start --dry-run`) to compile, plus the anonymous Apex or manual check named in the task.

## 1. Prerequisites

- [x] 1.1 Confirm `field-visit-core` is deployed to the `tamansafari` org (query `ApexClass` for `VisitLifecycleService` and `FieldDefinition` for `Visit_Form__c.Telemetry_Score__c`); verify both exist, and archive `field-visit-core` (or record why it stays open). Deployed (end-to-end visits VF-000059/65/66/67 use it); archived 2026-10-21 as `2026-10-21-field-visit-core`, with its tasks 1.1 (device camera test) and 6.5 (Apex tests, waived for demo) still open.
- [x] 1.2 In n8n, run a one-node test using credential `SF_TamanSafari` (GET `/services/data/v68.0/`); verify it reaches the `tamansafari` scratch org, and record which Salesforce user it is authorized as (design D7)
- [x] 1.3 List models for credential `OpenAI account` in the n8n OpenAI node; verify `6-luna` is available, or record the substitute model in design D10

## 2. Data model, settings and security metadata

- [x] 2.1 Enable Activities and Reports on `Visit_Form__c` and add the 17 fields from design D1 (incl. the `Total_Visit_Score__c` formula); verify the deploy succeeds and Tooling `FieldDefinition` lists every field
- [x] 2.2 Add `Verified_Score_Threshold__c`, `AI_Callback_Timeout_Minutes__c`, `AI_Max_Attempts__c` to `Field_Sales_Config__mdt` with values 75 / 30 / 3 on `Default`, and the matching getters (blank → default) in `FieldSalesConfig`; verify with anonymous Apex that the getters return 75 / 30 / 3
- [x] 2.3 Create custom permission `Review_Visit_Investigation`, custom notification type `Field_Visit_Flagged`, and the Bahasa Indonesia Custom Labels for alerts, the lock error and the quick action; verify they deploy
- [x] 2.4 Create External Credential `N8N_Webhook` (custom protocol, principal `Default`, parameter `WebhookSecret`, header `X-TS-Webhook-Secret`) and Named Credential `N8N_Visit_Scoring` (`https://n8n.langitkreasi.com`); verify both deploy and the principal shows in Setup
- [x] 2.5 Update `Field_Visit_Rep`, `Field_Visit_Manager`, `Field_Visit_Admin` with the FLS in design D13, `Review_Visit_Investigation` (manager, admin) and External Credential principal access (rep, admin); create `Field_Visit_AI_Integration` (class access only, no `Visit_Form__c` object permission); verify by retrieving the permission sets and checking each entry

## 3. Trigger-based lock

- [x] 3.1 Add `VisitLock` (static `systemWrite`, `runAsSystem`) and `VisitFormTrigger` + `VisitFormTriggerHandler.beforeUpdate` lock logic (design D2); verify the dry-run deploy compiles
- [x] 3.2 Wrap the post-completion writes in `StaleVisitCancelJob` (and any other existing service that updates non-in-progress visits) with `VisitLock.runAsSystem`; verify by grep that every `Visit_Form__c` update outside check-in, draft and check-out goes through it
- [x] 3.3 Deploy the trigger together with a destructive change removing validation rule `Lock_Completed_Visits`; verify with anonymous Apex as a `Field_Visit_Rep` user that editing a completed visit's summary fails, as a `Field_Visit_Manager` user that changing only `Investigation_Status__c` to `Excused / Valid` succeeds but changing the summary fails, and as admin that edits succeed

## 4. Routing and manager alerts

- [x] 4.1 Implement `VisitRoutingService` (`checkOutFlags`, `tier`, investigation rules, alert marking; design D8); verify with anonymous Apex calls to the pure methods for every tier and fraud-flag scenario in `specs/visit-verification-routing/spec.md`
- [x] 4.2 Wire the trigger: on In Progress → Completed set `AI_Scoring_Status__c = Pending` and apply check-out flags (before); enqueue scoring and alerts (after); on AI status → Scored apply tier and injection flag; verify by completing a duplicate-photo visit in the org and checking the tier is Flagged immediately with status Pending
- [x] 4.3 Implement `VisitManagerAlertQueueable` (Task, `Field_Visit_Flagged` bell, email; per-channel try/catch; skip when no manager; design D9); verify by flagging a visit of a rep whose `ManagerId` is set: exactly one Task, one notification and one email; flag it again and check nothing new is sent

## 5. Outbound scoring

- [x] 5.1 Implement `VisitAIPayload.build` with the explicit allowlist in design D6; verify with anonymous Apex that the JSON for a visit with a contact and account contains no name, phone, email or coordinate keys
- [x] 5.2 Implement `VisitAIScoringQueueable` (≤ 50 callouts per job then chain, callouts before the single update, request id, attempts, Pending/Failed on error; design D5) inside `VisitLock.runAsSystem`; verify against a temporary n8n test webhook that a completed visit becomes `Sent` with a 32-char request id and attempt 1, and with the workflow inactive that it returns to `Pending` with `AI_Last_Error__c`
- [x] 5.3 Implement `VisitAIScoringSweepJob` (design D11); verify with anonymous Apex that a visit `Sent` 35 minutes ago is re-sent with attempt 2, and one at the maximum attempts becomes `Failed`
- [x] 5.4 Implement `VisitAIScoringController.retry` and the headless quick action `retryAiScoring` on `Visit_Form__c` (admin only; design D12); verify that retrying a `Failed` visit resets attempts and sends it, and that the action is rejected for a non-admin

## 6. Write-back endpoint

- [x] 6.1 Implement `VisitScoreResource` (`/visit-score/v1`; validation, clamping, request-id match, idempotency, failure handling, status codes in design D7) inside `VisitLock.runAsSystem`; verify with `sf api request rest` (or curl with a session token) for each row of the D7 table: accepted, duplicate, 404, 409 stale id, 400 non-numeric, clamped 27 → 20
- [ ] 6.2 Verify least privilege: as the `Field_Visit_AI_Integration` user, a direct sObject PATCH of `Is_Outside_Geofence__c` on a visit is rejected, while the endpoint call succeeds

## 7. n8n workflow `cyJZOb93rZb7boWV`

- [x] 7.1 Create n8n header-auth credential `TS_Visit_Webhook_Secret` with a generated secret and set the same value on the `N8N_Webhook` principal in Salesforce Setup; verify a request without the header gets 403 from the webhook
- [x] 7.2 Build nodes 1–7 from design D10 through the n8n MCP (read SDK reference, get node types, `validate_node_config` per node, `validate_workflow`, `update_workflow`); verify `validate_workflow` passes
- [x] 7.3 Write the system prompt from the design D10 outline with the JSON output schema; verify with `test_workflow` on three sample payloads (coherent discovery, filler summary, injection attempt) that scores fall in the spec's expected ranges and injection sets `injection_suspected` with summary score 0
- [x] 7.4 Point node 2 at the scratch org, activate the workflow, and assign `Field_Visit_AI_Integration` to the `SF_TamanSafari` user; verify a completed visit in the org reaches `Scored` with an Indonesian audit summary

## 8. Manager views, layout and report

- [x] 8.1 Add "AI Score" and "Verification" sections to the `Visit_Form__c` layout or record page (design D13); verify as a rep that only the scores are visible, and as a manager that tier, flags, audit summary and investigation fields are visible
- [x] 8.2 Create list views `Flagged_Pending_Review`, `Coaching_Needed`, `Scoring_Failed` (design D14); verify each shows the expected visits for a manager user
- [x] 8.3 Create report type `Field_Visits`, folder `Field Visit Reports` (shared with managers) and matrix report `Weekly_Coaching`; verify it shows tier counts and average total per rep for the last 7 days

## 9. Deployment script and end-to-end checks

- [x] 9.1 Extend `scripts/apex/post-deploy.apex` to schedule `VisitAIScoringSweepJob` at minutes 0/15/30/45 (skipping existing jobs) and assign `Field_Visit_AI_Integration`; verify four `CronTrigger` rows exist after running it
- [x] 9.2 End to end, coherent visit: complete a long on-site visit with a detailed summary; verify it reaches `Scored`, the total equals telemetry + AI, the tier is `Verified` or `Coaching Needed`, and no manager alert is sent
- [x] 9.3 End to end, flagged visit: complete an off-site short visit with a filler summary; verify it is Flagged at check-out, the manager gets one alert, AI scoring later fills in the scores, and no second alert is sent
- [x] 9.4 End to end, outage: deactivate the n8n workflow, complete a visit, run the sweep until attempts are exhausted; verify the visit is `Failed` with no tier and appears in `Scoring_Failed`, then reactivate, use **Retry AI Scoring**, and verify it reaches `Scored`
- [x] 9.5 Add the change 2 production items (Apex tests for both specs, dedicated JWT integration user, Platform-Event send path, UU PDP legal sign-off) to a `production-notes.md` in this change folder; verify the file lists each item

## Workflow follow-up

- Archive `visit-ai-scoring` after review and the end-to-end checks pass.
- Then start change 3, **`visit-audit-map`** (see `field-visit-core` proposal "Follow-up Changes" item 2). It can now also show the tier, flag reasons and AI audit summary next to the map.
