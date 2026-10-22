# Proposal

## Why

`field-visit-core` gives every completed visit a deterministic 0–50 telemetry score, but nothing judges whether the BANT data and meeting summary are coherent and genuine, and nothing tells a manager which visits need attention. The production org has no Einstein generative AI, so the AI half of the score (`Taman_Safari_Spec.md` §5.2 Part 2) and the routing rules (§5.2 Part 3) are delivered through n8n (`https://n8n.langitkreasi.com`) and OpenAI instead of Prompt Builder.

## What Changes

- On check-out, a completed visit is queued for AI scoring. Salesforce sends a PII-free payload (visit id, request id, purpose, BANT and package values, meeting summary) to an n8n webhook through a Named Credential with a shared-secret header.
- n8n workflow `cyJZOb93rZb7boWV` asks OpenAI for a consistency score (0–20), a summary score (0–30), an Indonesian audit summary with red flags, and a prompt-injection flag, then returns them to Salesforce.
- New Apex REST endpoint receives the result using n8n credential `SF_TamanSafari`. It accepts only the current request id for a visit in `Sent`, clamps scores, stores them, and is idempotent.
- Scoring status `Pending → Sent → Scored`, with retries (callback timeout 30 min, max 3 attempts) and a final `Failed` state. Failed visits get **no tier**. They appear in a "Scoring Failed" list view, and an admin can retry them.
- Total score (0–100) and verification tier (`Verified` ≥ 75, `Coaching Needed` 55–74, `Flagged for Investigation` < 55) are set once AI scores arrive.
- **Deterministic fraud flags route at check-out**, without waiting for AI: duplicate photo, or off-site check-in combined with a short visit, set `Flagged for Investigation` and alert the manager immediately. A suspected prompt injection also flags the visit.
- Manager alert for flagged visits: Task, bell notification, and email to the rep's `ManagerId`, linking the visit and AI audit summary (one alert per visit). Managers set investigation status (`Excused / Valid`, `Rejected / Fake Visit`).
- Coaching: "Coaching Needed" list view and a weekly coaching report.
- Visibility: reps see their AI and total scores. The audit summary, tier, flag reasons, and investigation status are for managers and admins only.
- New settings: verified threshold (75), callback timeout (30 min), max attempts (3). The existing AI alert threshold (55) becomes the coaching/flag boundary.
- Spec deviation: tier picklist values drop the score ranges from their labels (`Verified`, `Coaching Needed`, `Flagged for Investigation`), because fraud flags can put a high-scoring visit in the flagged tier.

## Capabilities

### New Capabilities
- `visit-ai-scoring`: Sending completed visits to the external AI evaluator, the scoring rubric, result write-back, scoring status, retries, failure handling, and privacy of the payload.
- `visit-verification-routing`: Total score, verification tier, fraud flags, investigation workflow, manager notifications, and coaching visibility.

### Modified Capabilities
<!-- None. field-visit-core is not archived yet, so its capabilities are not in openspec/specs/. The new AI settings are specified inside the new capabilities and stored in the existing Field_Sales_Config__mdt. -->

## Impact

- **Metadata (new):** fields on `Visit_Form__c` (AI scores, status, request tracking, total formula, tier, flag reasons, investigation); fields on `Field_Sales_Config__mdt`; Named Credential + External Credential for n8n; custom notification type; permission set for the n8n integration user; list views; custom report type and weekly coaching report.
- **Code (new):** `Visit_Form__c` trigger and handler; Queueable callout; scheduled retry sweep; Apex REST endpoint; routing service; reuses `FieldSalesConfig`.
- **Code (changed):** `Field_Visit_Rep`, `Field_Visit_Manager`, `Field_Visit_Admin` permission sets (FLS for new fields).
- **External:** n8n workflow `cyJZOb93rZb7boWV` (Webhook → OpenAI → Salesforce HTTP Request), n8n credentials `OpenAI account` and `SF_TamanSafari`, and a new header-auth credential for the webhook secret.
- **Privacy:** visit summaries are processed by OpenAI outside Indonesia (cross-border transfer under UU PDP). The payload carries no names, phone numbers, emails, or signatures. Legal approval is required before production.
- **Depends on:** `field-visit-core` deployed. Archive it before or alongside this change.
