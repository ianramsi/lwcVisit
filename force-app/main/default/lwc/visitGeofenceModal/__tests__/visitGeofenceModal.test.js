import { createElement } from "lwc";
import VisitGeofenceModal from "c/visitGeofenceModal";

describe("c-visit-geofence-modal", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("soft mode: requires reason before confirming and returns chosen reason", async () => {
    const element = createElement("c-visit-geofence-modal", {
      is: VisitGeofenceModal
    });
    element.isHardBlock = false;
    element.distanceMeters = 450;
    element.radiusMeters = 300;
    document.body.appendChild(element);

    let closeDetail = null;
    element.addEventListener("close", (evt) => {
      closeDetail = evt.detail;
    });

    await Promise.resolve();

    // Confirm button should be disabled initially
    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const confirmBtn = Array.from(buttons).find((b) => b.variant === "brand");
    expect(confirmBtn.disabled).toBe(true);

    // Click reason pill
    const pills = element.shadowRoot.querySelectorAll(".touch-pill");
    expect(pills.length).toBe(3);
    pills[0].click();

    await Promise.resolve();

    // Confirm button should now be enabled
    expect(confirmBtn.disabled).toBe(false);
    confirmBtn.click();

    await Promise.resolve();

    expect(closeDetail).not.toBeNull();
    expect(closeDetail.confirmed).toBe(true);
    expect(closeDetail.reason).toBe("Weak GPS / Indoor Tower");
  });

  it("hard mode: renders blocking message and back button", async () => {
    const element = createElement("c-visit-geofence-modal", {
      is: VisitGeofenceModal
    });
    element.isHardBlock = true;
    element.distanceMeters = 500;
    element.radiusMeters = 300;
    document.body.appendChild(element);

    let closeDetail = null;
    element.addEventListener("close", (evt) => {
      closeDetail = evt.detail;
    });

    await Promise.resolve();

    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const backBtn = Array.from(buttons).find((b) => b.variant === "brand");
    expect(backBtn).toBeDefined();
    backBtn.click();

    await Promise.resolve();

    expect(closeDetail).not.toBeNull();
    expect(closeDetail.confirmed).toBe(false);
  });
});
