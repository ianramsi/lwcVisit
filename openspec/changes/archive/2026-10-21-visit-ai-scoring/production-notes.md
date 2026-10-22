# Production Recommendations

> Written while applying `visit-ai-scoring` (change 2). The demo ships as is. Resolve these before any production rollout. Items carried over from change 1 are in `../field-visit-core/production-notes.md`.

## Must fix

1. **Apex tests for both specs**
   - The demo waived test classes. Production needs `*Test.cls` for every scenario in `specs/visit-ai-scoring` and `specs/visit-verification-routing`, plus the edge cases of design D2 (lock decisions for rep, manager, admin and system writes) and D7 (every row of the status table, clamping, duplicate delivery).
   - Cover the callout paths with `HttpCalloutMock`, the trigger with bulk data (200 visits), and the manager alert with and without a manager. Target at least 85% coverage on the new classes.

2. **Dedicated integration user with JWT**
   - In the demo, n8n writes results as the user who authorized `SF_TamanSafari` (Team Lead Demo, a System Administrator), so the least-privilege permission set `Field_Visit_AI_Integration` narrows nothing.
   - Create a Salesforce user on the `Minimum Access - API Only Integrations` profile with only `Field_Visit_AI_Integration`, and switch the n8n credential to a Salesforce JWT bearer flow (an authorization-code login is not possible for an API-only user). Then run task 6.2 for real: log in as that user, check that a direct `PATCH` of `Is_Outside_Geofence__c` on a visit is refused and that `POST /services/apexrest/visit-score/v1` works.

3. **UU PDP legal sign-off**
   - Meeting summaries are processed by OpenAI outside Indonesia (cross-border transfer). The payload carries no names, phone numbers, emails, coordinates, photos or signatures, but reps can type personal data into the free-text summary.
   - Get Taman Safari's legal approval, and consider a warning on the summary field or a redaction step in n8n, before production.

4. **Platform Event send path**
   - The scoring job runs as the rep, so every rep needs access to the `N8N_Webhook` principal, and could in theory call the webhook from their own Apex. Publish a Platform Event on check-out instead and subscribe to it with a trigger that runs as the integration user, which then alone holds the principal access.
   - This also removes the dependency on the rep's field access that caused the `No such column` failure found while applying this change (see `design.md`, Implementation Notes).

5. **Webhook secret handling**
   - Done for the demo (task 7.1): `TS_Visit_Webhook_Secret` exists in n8n (header `X-TS-Webhook-Secret`), the `WebhookSecret` parameter is set by hand on the `N8N_Webhook` principal, and the `Receive Visit` node uses Header Auth. A POST without the header gets 403.
   - For production: use a generated secret, rotate it on a schedule, re-run the no-header check after each rotation, and never redeploy the `N8N_Webhook` External Credential metadata (it can wipe the principal's secret).

## Should fix

6. **Move off the scratch-org identity in n8n**: update node `Config` (`sfInstanceUrl`) and re-authorize `SF_TamanSafari` after any scratch-org refresh, and point both at the production org with its own credential.
7. **Role hierarchy**: record access for managers follows the role hierarchy (OWD Private). Assign roles to reps and managers in production, or the manager list views, the weekly report and the alerts show nothing for a non-admin manager.
8. **Manager callout access**: `Field_Visit_Manager` has no `N8N_Webhook` principal access, so a manager's own visits are sent by the sweep job (up to 15 minutes later). Remove this lag with the Platform Event path (item 4), or grant the access.
9. **Retry button visibility**: the `Retry AI Scoring` action appears on the layout for every user and is refused for non-admins. Put it on a layout or record page used only by admins.
10. **Model and prompt governance**: the model id (`openai/gpt-6-luna`) lives in node `Config` and the rubric in node `Score Visit`. Add a regression set of sample payloads (coherent, filler, injection) and re-run it on every prompt or model change. Review how often the audit summary disagrees with manager decisions.
11. **Write-back retry window**: the write-back retries 5 times, 5 seconds apart (n8n's cap), which covers the race where the callback arrives before the request id is committed. If that window is not enough in production, raise the Salesforce-side commit speed or add a short delay before the 202 response.

## Nice to have

12. Alert text review by the business: Task, bell and email wording are Custom Labels (`Visit_Alert_*`) and can be edited without code.
13. Email deliverability: the manager alert uses `Messaging.sendEmail` with the manager's user email. Check the org's email deliverability setting and the daily single-email limit.
14. A dashboard on `Scoring Failed` volume and tier mix per week, built on the `Field_Visits` report type.

## Follow-ups found in the end-to-end checks (tasks 7.x and 9.x)

15. **`Manager_Alerted_At__c` is stamped even when the owner has no manager.**
    - `VisitRoutingService.markFlagged` sets the field and returns "alert needed". `VisitManagerAlertQueueable` then logs and skips because the owner has no `ManagerId`.
    - Seen on VF-000059 (`a03Bh00000KniFiIAJ`, owner Team Lead Demo, no manager): flagged, `Manager_Alerted_At__c` stamped at check-out, no Task, no email, no bell.
    - Effect: the field reads "alerted" although nobody was alerted, and giving the rep a manager later will not trigger the alert, because the one-alert guard is already set.
    - Decision: left unchanged in the demo. Fix by stamping the field only after at least one channel was sent (in `VisitManagerAlertQueueable`), or by leaving it blank when the owner has no manager.
