# LWC Design Brief: Field Visit Experience

Handoff for the **Design Agent**. It defines *what* the visit LWC must let reps do, which data and server calls each screen has, and the constraints. Layout, visual hierarchy, component composition, and micro-interactions are the Design Agent's job.

- Behavior source of truth: `specs/` in this change. If this brief and a spec disagree, the spec wins.
- Server contract: `design.md` § D3. The UI must not compute distances, durations, flags, or scores.
- Out of scope here: the manager audit map (change 3) and AI score display (change 2).

## 1. Users and context

| | |
|---|---|
| Primary user | Corporate B2B sales rep, ~100 users, Bahasa Indonesia speakers |
| Device | Phone in the Salesforce Mobile App (iOS + Android), often one-handed, outdoors, weak signal, in front of a client |
| Secondary | Same component on desktop (Home / App page / Account or Lead record page) |
| Session length | 10–60 min, with the app likely backgrounded or closed mid-visit |

Design priorities, in order: **(1) fast and obvious in front of a client, (2) never lose entered data, (3) make the rules visible before they bite (distance, duration, proof), (4) large tap targets and pill/button groups instead of small dropdowns.**

## 2. Placement

One component exposed to `lightning__AppPage`, `lightning__HomePage`, `lightning__Tab` (mobile nav), and `lightning__RecordPage` (Account, Lead), for both Small and Large form factors. On a record page the target is preselected. It must render well at phone width (≈360–430 px).

## 3. Flow

```
            open component
                  |
        getActiveVisit() ---- open visit? ---- yes ----------------+
                  | no                                             |
                  v                                                v
 [S1] Target & Check-In                                [S2] Active Visit ...
      choose Account or Lead  -> target card                       |
      address present? -> auto-geocode via Geoapify & Triggers     |
      location lock toggle -> default locked (protects pin/quota)  |
      no coordinates? -> "Update address" | "Pin my location"     |
      Check In -> UI button lock + spinner -> previewGeofence()   |
         inside --------------------------> checkIn() -------------+
         outside + blocked  -> blocking modal (distance, limit)    |
         outside + allowed  -> warning modal + exception-reason    |
                               pills -> Confirm -> checkIn() ------+
                               (captures & reverse-geocodes check-in addr)
                                                                   v
 [S2] Active Visit:  telemetry bar (timer, location pill) + contact + purpose + live photo
                                                                   |
 [S3] Qualification:  BANT + packages + summary + PDP consent + client signature
                                                                   |
 [S4] Check-Out:  pipeline action + Check-In vs Check-Out Address Verification
         (live reverse-geocode check-out addr & distance badge)
         elapsed < min duration -> short-visit modal (Stay | Confirm early check-out)
         completeVisitCheckOut() -> saves check-out address & scores
                                                                   v
 [S5] Completion Summary: telemetry score breakdown + address match audit
 Any open state: "Cancel visit" -> reason pills -> cancelVisit()
```

S2–S4 are steps of one open visit. The rep may move back and forth between them. Whether they appear as steps, tabs, or one long scroll is a design decision. Check-out must show clearly what's still missing.

## 4. Screens and their content

### S1. Target selection and check-in
- Toggle: **Existing Account** / **Lead**. Searchable lookup for each.
- **Auto-Geocode Integration (Geoapify & Triggers)**: When an Account or Lead address is created or updated, `AccountTrigger` / `LeadTrigger` automatically invokes `GeocodeAddressQueueable` to resolve coordinates via Geoapify API (`https://api.geoapify.com/v1/geocode/search`), writing them to `Visit_Pin_Location__c` and setting `Location_Source__c = 'Located'`. If a target is loaded without coordinates, `loadTarget` triggers an on-demand forward geocode fallback.
- Target card: name, address, location status: *Located* (green) / *Rep pinned (unverified)* (yellow) / *Manager verified* / *No location* (red).
- **Location Lock Toggle (`Is_Location_Locked__c`)**: A toggle switch situated under the location status badge. Default state is **Locked** (*Lokasi Terkunci*). While locked, manual address updates on the record will NOT overwrite the map pin coordinates, protecting verified pins and Geoapify API quota. When toggled to **Unlocked** (*Terbuka*), saving a modified address will re-geocode and adjust the map pin.
- No location: blocks check-in, offers **Update address** (navigate to record edit) and **Pin my current location** (`pinTargetLocation`). Pinning needs a confirmation that explains it is recorded and capped until a manager verifies it.
- **Check In button & UI Idempotency**: Tapping "Check In" immediately locks the button (`disabled = true`), renders an inline spinning indicator, and updates the label to *"Memproses Check-In..."*. This prevents double-taps ("rage clicking") and duplicate transaction dispatch while GPS acquisition (`getCurrentLocation`), server geofence preview (`previewGeofence`), and check-in (`checkIn`) execute. While acquiring GPS: progress state and accuracy shown (e.g. "±35 m"). Reverse geocodes rep coordinates to `Check_In_Address__c`.
- Outside-geofence **warning modal** (soft mode): exact distance vs radius, a statement that the score will be lower, required single-select pills: *Weak GPS / Indoor Tower*, *Met at External Cafe/Restaurant*, *Different Branch/Building*, **Confirm Check-In** disabled until one is chosen.
- Outside-geofence **blocking modal** (hard mode): distance vs radius, no override.
- Already-open-visit error: route to the open visit.

### S2. Active visit
- **Telemetry bar** (persistent across S2–S4, compact): elapsed timer `MM:SS` → `H:MM:SS`, location pill *GPS Verified (XX m)* (green) or *Off-Site Check-In (XXX m)* (orange), target name.
- **Contact** (Account targets only): pick from the Account's contacts, or **+ Quick Create Contact** (name, mobile, email, department, role). Lead targets show the Lead as the contact person, read-only.
- **Visit purpose** (single-select pills): *Initial Canvassing / Discovery*, *Follow-Up / Proposal Review*, *Final Confirmation / Contracting*.
  - Follow-Up and Final Confirmation for Accounts: an **open Opportunity picker**. Selecting one prefills S3 and shows a "prefilled from last visit" hint.
- **Proof photo**: opens `photoCaptureModal` (live camera). After capture, show a thumbnail with time and a **Retake** option. If the server flags a duplicate, show a non-accusatory warning.

### S3. Qualification
Field groups (values: `Taman_Safari_Spec.md` §3.3D):

| Group | Fields | Suggested control |
|---|---|---|
| Need | Preferred park (6) · Event type (4) · Interested packages (multi: Tickets, Hotel, Catering, Venue) · Estimated pax | pills / multi-select pills / numeric stepper or input |
| Budget | Budget per pax (3 bands) · Total estimated budget IDR · Budget status (3) | pills / currency input with thousand separators / pills |
| Authority | PIC department (5) · Decision role (3) · Final approver identified | pills / pills / toggle |
| Timeline | Target event date · Preferred day type (2) · Booking urgency (4) | date / toggle pills / pills |
| Summary | Meeting summary (long text, required) | textarea |
| Consent | UU PDP consent statement + checkbox (optional) | checkbox |
| Client signature | **Ask client to sign** → `signaturePadModal` (signer name prefilled, editable) **or** **Client can't sign** → reason pills (*Client Declined to Sign*, *Signer Not Available*, *Other*) | buttons / modal |

- **Final Confirmation** hides budget per pax, budget status, PIC department, decision role, final approver, and booking urgency. Their values are kept.
- Inline validation: pax > 0, budget ≥ 0, event date not in the past.
- **Saving**: data is saved to the server (`saveVisitDraft`) at least when leaving a step and after a short pause in typing. Show a subtle saved / saving / failed-to-save status. A failed save must be retryable and must never discard local input.

### S4. Check-out
- **Readiness checklist**: purpose ✓, contact ✓, photo ✓, summary ✓, signature or declined ✓. Each unmet item links to where it's fixed. The check-out button is disabled until all are met.
- **Verifikasi Lokasi Check-In & Check-Out Card (Option A - Soft Check)**:
  - Fetches live check-out reverse-geocoded address via `reverseGeocodeLive` and compares it with `checkInAddress`.
  - Computes distance between check-in and checkout coordinates.
  - Displays side-by-side addresses and a status badge:
    - `✓ Sesuai Lokasi` (green badge) if checkout distance ≤ 300m.
    - `⚠️ Luar Lokasi (Xm)` (yellow/warning badge) if checkout distance > 300m. Check-out is still permitted for manager audit inspection.
- **Pipeline action**, depending on context:
  - Lead target: checkbox **Convert Lead to Account, Contact & Opportunity**.
  - Account target with no linked Opportunity: checkbox **Create New Opportunity**. Requires a target event date and says so.
  - Linked Opportunity: **Update Opportunity** (stage dropdown of active stages, amount, close date).
- **Complete Visit & Check Out** acquires GPS and reverses coordinates to `Check_Out_Address__c`. If GPS fails, offer "check out without location" with a warning that this lowers the score.
- **Short-visit modal** when elapsed < min duration: explains the flag and score penalty. Buttons: **Stay in meeting** (primary) and **Confirm early check-out**.
- **Completion screen (S5)**: duration, location / duration / proof / telemetry scores (x/20, x/15, x/15, x/50), verified Check-In & Check-Out address audit card, links to the created Event, Opportunity, or converted records, and a **Start new visit** action.

### Cancel visit (from S2–S4)
Secondary, de-emphasized action. Reason pills: *Client Not Available*, *Wrong Target Selected*, *Rescheduled*. Confirmation required.

## 5. States every screen must cover
Loading, empty (no contacts, no open opportunities), GPS acquiring / denied / low accuracy, camera denied / unavailable (live photo required, no file-picker fallback), offline or server error (keep input, allow retry), server-side rejection messages (shown verbatim from `AuraHandledException`), and a resumed visit after the app was reopened.

## 6. Reused components (adjust, don't replace)
- `photoCaptureModal`: live camera, watermark band. Output becomes max 1280 px, JPEG 0.7.
- `signaturePadModal`: gains a signer-name field and an inline error instead of `alert()`.

Both open as `LightningModal`. The Design Agent may restyle them within SLDS.

## 7. Constraints
- Lightning Web Components with SLDS and Lightning base components only. No external UI libraries or fonts. Must also work inside the Salesforce Mobile App container.
- Location via `lightning/mobileCapabilities` `getLocationService()`, with fallback to `navigator.geolocation`.
- All user-visible copy as Custom Labels, authored in Bahasa Indonesia.
- Accessibility: WCAG 2.1 AA contrast. Status is never conveyed by color alone (the location pill needs an icon and text). Tap targets ≥ 44 px.
- No client-side computation of distance, duration flags, or scores. Display only what the server returns. The timer is purely cosmetic, based on `serverNow`.

## 8. Expected deliverables from the Design Agent
1. Component breakdown: parent + child LWCs, each one's responsibility, and the events and data passed between them.
2. A wireframe or mockup per screen (S1–S4, completion, cancel) at phone width, plus desktop adaptations.
3. All modals and the states in §5.
4. Interaction notes: step navigation, save timing, timer, disabled and enabled rules.
5. A list of Custom Labels with their Bahasa Indonesia text.

Save the output in this change folder as `lwc-design.md` (plus any assets in `lwc-design/`). Task group 7 in `tasks.md` implements from it.
