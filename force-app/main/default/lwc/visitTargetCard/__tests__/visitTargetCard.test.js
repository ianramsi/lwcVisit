import { createElement } from "lwc";
import VisitTargetCard from "c/visitTargetCard";

describe("c-visit-target-card", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("renders location lock toggle when target has coordinates and defaults to locked", async () => {
    const element = createElement("c-visit-target-card", {
      is: VisitTargetCard
    });
    element.targetContext = {
      name: "Acme Corp",
      targetType: "Account",
      hasCoordinates: true,
      latitude: -6.7,
      longitude: 106.9,
      isLocationLocked: true,
      locationSource: "Located"
    };
    element.address = "Jl. Raya Bogor No. 1";
    document.body.appendChild(element);

    await Promise.resolve();

    const lockBar = element.shadowRoot.querySelector(".location-lock-bar");
    expect(lockBar).not.toBeNull();

    const toggle = element.shadowRoot.querySelector(".lock-toggle-input");
    expect(toggle).not.toBeNull();
    expect(toggle.checked).toBe(true);

    const title = element.shadowRoot.querySelector(".location-lock-title");
    expect(title.textContent).toContain("Lokasi Terkunci");
  });

  it("dispatches locationlockchange when user toggles the lock button", async () => {
    const element = createElement("c-visit-target-card", {
      is: VisitTargetCard
    });
    element.targetContext = {
      name: "Acme Corp",
      targetType: "Account",
      hasCoordinates: true,
      latitude: -6.7,
      longitude: 106.9,
      isLocationLocked: true,
      locationSource: "Located"
    };
    document.body.appendChild(element);

    await Promise.resolve();

    let capturedDetail = null;
    element.addEventListener("locationlockchange", (evt) => {
      capturedDetail = evt.detail;
    });

    const toggle = element.shadowRoot.querySelector(".lock-toggle-input");
    toggle.checked = false;
    toggle.dispatchEvent(new CustomEvent("change"));

    expect(capturedDetail).toEqual({ isLocked: false });
  });

  it("hides location lock toggle when target is unlocated", async () => {
    const element = createElement("c-visit-target-card", {
      is: VisitTargetCard
    });
    element.targetContext = {
      name: "New Lead",
      targetType: "Lead",
      hasCoordinates: false
    };
    document.body.appendChild(element);

    await Promise.resolve();

    const lockBar = element.shadowRoot.querySelector(".location-lock-bar");
    expect(lockBar).toBeNull();
  });
});
