# Production Recommendations

> Findings from `/openspec-verify-change` on 2026-10-19. The demo ships as is. Resolve these before any production rollout.

## Must fix

1. **Check-out and check-in addresses can silently stay blank**
   - `VisitLifecycleService.completeVisit` calls `GeoapifyService.reverseGeocode` after the pipeline and Event DML. Salesforce rejects a callout after uncommitted DML, and `GeoapifyService` swallows the error, so `Check_Out_Address__c` is never saved.
   - `checkIn` has the same problem when `loadTarget` has just auto-geocoded and written a pin.
   - Fix: reverse-geocode before the savepoint and any DML, or have the LWC send the address it already gets from `reverseGeocodeLive`. This also restores design D5 ("no callouts in this transaction").

2. **Auto-geocode overwrites existing pins**
   - `VisitGeofenceService.loadTarget` geocodes any target with an address but no billing/lead geocode, and then replaces `Visit_Pin_Location__c` and sets `Location_Source__c = 'Located'`.
   - A `Rep Pinned` or `Manager Verified` pin is lost, the 12-point rep-pin cap no longer applies, and a shipping-only geocode is dropped.
   - Fix: skip auto-geocode when a pin exists or any coordinate already resolved. Never overwrite a pin.

3. **Geoapify API key is hard-coded in `GeoapifyService.cls`**
   - Move it to a Named Credential (preferred) or the `GeoLocation_API_Key` Custom Label, as design D3 says.
   - Rotate the key, since it is now in source files.

## Should fix

4. **Update spec and design for `Located`** — add the value to design D1 and the `visit-geofence` spec, and revise the "Address not yet geocoded" scenario, which now applies only after a geocode failure.
5. **Geocode callouts on read paths** — `getTargetContext` and `previewGeofence` call Geoapify (25 s timeout) on every call for an unlocated target, and a failure is not cached. Geocode only in `getTargetContext` and remember failures.
6. **Hard-coded UI strings** — about 26 visible literals remain in `lwc/*/*.html` (for example `visitCheckoutPanel.html`, `visitQualificationForm.html`, `fieldVisitExperience.html`). Move them to Custom Labels (design D11) and reopen task 7.8 if needed.
7. **Apex tests** — waived for the demo. Production needs `*Test.cls` for every scenario in the specs and ≥ 85% coverage (tasks 3.x to 6.x, 6.5).
8. **Device verification** — run tasks 1.1 and 9.1 to 9.3 on real iOS and Android phones in the Salesforce Mobile App (camera, full visit, off-site Lead conversion, force-close and resume), and record the result in `design.md` Risks.

## Nice to have

9. Add `FOR UPDATE` when `checkOut` loads the visit (design D5 step 1).
10. `scripts/apex/post-deploy.apex` selects users by profile name (`Standard User`, `System Administrator`). Assign permission sets to named users or a group in production, and confirm `User.ManagerId` is set for every rep.
11. Confirm the `StaleVisitCancelJob` `CronTrigger` exists in the target org after deploy.
