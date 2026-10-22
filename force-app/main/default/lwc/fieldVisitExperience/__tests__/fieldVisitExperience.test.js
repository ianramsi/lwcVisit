import { createElement } from "lwc";
import FieldVisitExperience from "c/fieldVisitExperience";
import getActiveVisit from "@salesforce/apex/VisitController.getActiveVisit";
import getTargetContext from "@salesforce/apex/VisitController.getTargetContext";
import previewGeofence from "@salesforce/apex/VisitController.previewGeofence";
import checkIn from "@salesforce/apex/VisitController.checkIn";
import completeVisitCheckOut from "@salesforce/apex/VisitController.completeVisitCheckOut";
import getAccountContacts from "@salesforce/apex/VisitController.getAccountContacts";
import getOpenOpportunities from "@salesforce/apex/VisitController.getOpenOpportunities";
import VisitGeofenceModal from "c/visitGeofenceModal";
import VisitShortDurationModal from "c/visitShortDurationModal";

// Mock Apex methods
jest.mock(
  "@salesforce/apex/VisitController.getActiveVisit",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/VisitController.getTargetContext",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/VisitController.previewGeofence",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/VisitController.checkIn",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/VisitController.saveVisitDraft",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/VisitController.completeVisitCheckOut",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/VisitController.getAccountContacts",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/VisitController.getOpenOpportunities",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

// Mock fieldVisitUtils
jest.mock(
  "c/fieldVisitUtils",
  () => ({
    getCurrentLocation: jest.fn().mockResolvedValue({
      latitude: -6.2088,
      longitude: 106.8456,
      accuracy: 12
    }),
    formatTimer: jest.fn().mockReturnValue("12:34"),
    formatCurrencyIDR: jest.fn((val) => "Rp " + val),
    parseCurrencyIDR: jest.fn((val) => Number(val))
  }),
  { virtual: true }
);

// Mock Modals
jest.mock("c/visitGeofenceModal", () => ({
  open: jest.fn()
}));
jest.mock("c/visitShortDurationModal", () => ({
  open: jest.fn()
}));
jest.mock("c/visitCancelModal", () => ({
  open: jest.fn()
}));
jest.mock("c/visitContactCreateModal", () => ({
  open: jest.fn()
}));
jest.mock("c/photoCaptureModal", () => ({
  open: jest.fn()
}));
jest.mock("c/signaturePadModal", () => ({
  open: jest.fn()
}));

// eslint-disable-next-line @lwc/lwc/no-async-operation
const flushPromises = () => new Promise((resolve) => setTimeout(resolve, 0));

const MOCK_TARGET_CONTEXT = {
  targetId: "001000000000001AAA",
  targetType: "Account",
  name: "PT Bank Central Asia Tbk",
  hasCoordinates: true,
  canPin: false,
  locationSource: "Located",
  radiusM: 300,
  allowOutsideCheckIn: true,
  minDurationMinutes: 10
};

const MOCK_ACTIVE_VISIT = {
  id: "a00000000000001AAA",
  name: "VF-0001",
  status: "In Progress",
  targetType: "Account",
  accountId: "001000000000001AAA",
  checkInTime: new Date(Date.now() - 700000).toISOString(),
  serverNow: new Date().toISOString(),
  distanceM: 45,
  isOutsideGeofence: false,
  hasPhoto: true,
  photoDocumentId: "069000000000001AAA",
  hasSignature: true,
  signedByName: "Hendrawan",
  draft: {
    visitPurpose: "Initial Canvassing / Discovery",
    contactId: "003000000000001AAA",
    meetingSummary: "Pembahasan gathering",
    pipelineAction: "Create Opportunity"
  }
};

describe("c-field-visit-experience", () => {
  beforeEach(() => {
    getActiveVisit.mockResolvedValue(null);
    getTargetContext.mockResolvedValue(MOCK_TARGET_CONTEXT);
    getAccountContacts.mockResolvedValue([]);
    getOpenOpportunities.mockResolvedValue([]);
    VisitShortDurationModal.open.mockResolvedValue({ confirmed: true });
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("resumes active visit when getActiveVisit returns an In Progress visit", async () => {
    getActiveVisit.mockResolvedValue(MOCK_ACTIVE_VISIT);

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    document.body.appendChild(element);

    await flushPromises();

    // Should render telemetry bar and active wizard (Step 1)
    const telemetryBar = element.shadowRoot.querySelector("c-visit-telemetry-bar");
    expect(telemetryBar).not.toBeNull();
    const activeInfo = element.shadowRoot.querySelector("c-visit-active-info");
    expect(activeInfo).not.toBeNull();
  });

  it("performs on-site check-in directly when previewGeofence reports inside", async () => {
    previewGeofence.mockResolvedValue({
      hasCoordinates: true,
      inside: true,
      distanceM: 45,
      radiusM: 300,
      allowOutsideCheckIn: true
    });
    checkIn.mockResolvedValue(MOCK_ACTIVE_VISIT);

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    element.recordId = "001000000000001AAA";
    element.objectApiName = "Account";
    document.body.appendChild(element);

    await flushPromises();

    // Trigger Check-In
    const bottomBar = element.shadowRoot.querySelector("c-visit-sticky-bottom-bar");
    expect(bottomBar).not.toBeNull();
    bottomBar.dispatchEvent(new CustomEvent("next"));

    await flushPromises();

    expect(checkIn).toHaveBeenCalledWith({
      targetId: "001000000000001AAA",
      lat: -6.2088,
      lng: 106.8456,
      accuracyM: 12,
      exceptionReason: null
    });
    expect(VisitGeofenceModal.open).not.toHaveBeenCalled();
  });

  it("opens geofence warning modal on soft-outside check-in and passes reason to checkIn", async () => {
    previewGeofence.mockResolvedValue({
      hasCoordinates: true,
      inside: false,
      distanceM: 450,
      radiusM: 300,
      allowOutsideCheckIn: true
    });
    VisitGeofenceModal.open.mockResolvedValue({
      confirmed: true,
      reason: "Weak GPS / Indoor Tower"
    });
    checkIn.mockResolvedValue({
      ...MOCK_ACTIVE_VISIT,
      isOutsideGeofence: true,
      distanceM: 450
    });

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    element.recordId = "001000000000001AAA";
    element.objectApiName = "Account";
    document.body.appendChild(element);

    await flushPromises();

    // Trigger Check-In
    const bottomBar = element.shadowRoot.querySelector("c-visit-sticky-bottom-bar");
    bottomBar.dispatchEvent(new CustomEvent("next"));

    await flushPromises();

    expect(VisitGeofenceModal.open).toHaveBeenCalled();
    expect(checkIn).toHaveBeenCalledWith({
      targetId: "001000000000001AAA",
      lat: -6.2088,
      lng: 106.8456,
      accuracyM: 12,
      exceptionReason: "Weak GPS / Indoor Tower"
    });
  });

  it("blocks check-in when outside geofence and allowOutsideCheckIn is false", async () => {
    previewGeofence.mockResolvedValue({
      hasCoordinates: true,
      inside: false,
      distanceM: 500,
      radiusM: 300,
      allowOutsideCheckIn: false
    });
    VisitGeofenceModal.open.mockResolvedValue({
      confirmed: false
    });

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    element.recordId = "001000000000001AAA";
    element.objectApiName = "Account";
    document.body.appendChild(element);

    await flushPromises();

    const bottomBar = element.shadowRoot.querySelector("c-visit-sticky-bottom-bar");
    bottomBar.dispatchEvent(new CustomEvent("next"));

    await flushPromises();

    expect(VisitGeofenceModal.open).toHaveBeenCalledWith(
      expect.objectContaining({
        isHardBlock: true,
        distanceMeters: 500
      })
    );
    expect(checkIn).not.toHaveBeenCalled();
  });

  it("completes check-out and transitions to S5 completion screen", async () => {
    getActiveVisit.mockResolvedValue(MOCK_ACTIVE_VISIT);
    completeVisitCheckOut.mockResolvedValue({
      ...MOCK_ACTIVE_VISIT,
      status: "Completed",
      durationMinutes: 25,
      locationScore: 20,
      durationScore: 15,
      proofScore: 15,
      telemetryScore: 50,
      eventId: "00U000000000001AAA",
      opportunityId: "006000000000001AAA"
    });

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    document.body.appendChild(element);

    await flushPromises();

    // Advance wizard from Step 1 -> Step 2
    const bottomBar = element.shadowRoot.querySelector("c-visit-sticky-bottom-bar");
    bottomBar.dispatchEvent(new CustomEvent("next"));
    await flushPromises();

    // Advance wizard from Step 2 -> Step 3
    bottomBar.dispatchEvent(new CustomEvent("next"));
    await flushPromises();

    // In Step 3, advance wizard -> Check-Out
    bottomBar.dispatchEvent(new CustomEvent("next"));
    await flushPromises();

    expect(completeVisitCheckOut).toHaveBeenCalled();
    const summary = element.shadowRoot.querySelector("c-visit-completion-summary");
    expect(summary).not.toBeNull();
  });

  it("normalizes Account_Contact targetType to Account and auto-selects single contact", async () => {
    getActiveVisit.mockResolvedValue({
      ...MOCK_ACTIVE_VISIT,
      targetType: "Account_Contact",
      draft: { ...MOCK_ACTIVE_VISIT.draft, contactId: "" }
    });
    getAccountContacts.mockResolvedValue([
      { id: "003000000000001AAA", name: "Budi Santoso", title: "Procurement Mgr" }
    ]);

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    document.body.appendChild(element);

    await flushPromises();

    const activeInfo = element.shadowRoot.querySelector("c-visit-active-info");
    expect(activeInfo).not.toBeNull();
    expect(activeInfo.targetType).toBe("Account");

    const bottomBar = element.shadowRoot.querySelector("c-visit-sticky-bottom-bar");
    expect(bottomBar).not.toBeNull();
    expect(bottomBar.isNextDisabled).toBe(false);
  });

  it("disables Step 1 next button for Account visit when contact is missing even if photo is present", async () => {
    getActiveVisit.mockResolvedValue({
      ...MOCK_ACTIVE_VISIT,
      targetType: "Account_Contact",
      draft: { ...MOCK_ACTIVE_VISIT.draft, contactId: "" }
    });
    getAccountContacts.mockResolvedValue([]);

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    document.body.appendChild(element);

    await flushPromises();

    const bottomBar = element.shadowRoot.querySelector("c-visit-sticky-bottom-bar");
    expect(bottomBar.isNextDisabled).toBe(true);
  });

  it("enables Step 1 next button for Lead visit when photo is present without requiring contactId", async () => {
    getActiveVisit.mockResolvedValue({
      id: "a00000000000002AAA",
      name: "VF-0002",
      status: "In Progress",
      targetType: "Lead",
      leadId: "00Q000000000001AAA",
      checkInTime: new Date(Date.now() - 700000).toISOString(),
      serverNow: new Date().toISOString(),
      distanceM: 10,
      isOutsideGeofence: false,
      hasPhoto: true,
      photoDocumentId: "069000000000001AAA",
      hasSignature: false,
      draft: {
        visitPurpose: "Initial Canvassing / Discovery"
      }
    });

    const element = createElement("c-field-visit-experience", {
      is: FieldVisitExperience
    });
    document.body.appendChild(element);

    await flushPromises();

    const activeInfo = element.shadowRoot.querySelector("c-visit-active-info");
    expect(activeInfo.targetType).toBe("Lead");

    const bottomBar = element.shadowRoot.querySelector("c-visit-sticky-bottom-bar");
    expect(bottomBar.isNextDisabled).toBe(false);
  });
});
