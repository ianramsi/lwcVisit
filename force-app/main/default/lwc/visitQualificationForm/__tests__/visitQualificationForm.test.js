import { createElement } from "lwc";
import VisitQualificationForm from "c/visitQualificationForm";

describe("c-visit-qualification-form", () => {
  beforeEach(() => {
    jest.useFakeTimers();
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
    jest.useRealTimers();
  });

  it("renders authority and budget details when purpose is Initial Canvassing", async () => {
    const element = createElement("c-visit-qualification-form", {
      is: VisitQualificationForm
    });
    element.purpose = "Initial Canvassing / Discovery";
    element.formData = {
      meetingSummary: "Pembahasan gathering",
      preferredPark: "TSI Bogor"
    };
    document.body.appendChild(element);

    await Promise.resolve();

    const authoritySection = element.shadowRoot.querySelector(".form-section:nth-of-type(6)");
    expect(authoritySection).not.toBeNull();
    const finalApproverCheckbox = element.shadowRoot.querySelector("lightning-input[data-field='finalApprover']");
    expect(finalApproverCheckbox).not.toBeNull();
  });

  it("hides authority and budget details when purpose is Final Confirmation", async () => {
    const element = createElement("c-visit-qualification-form", {
      is: VisitQualificationForm
    });
    element.purpose = "Final Confirmation / Contracting";
    element.formData = {
      meetingSummary: "Konfirmasi final",
      preferredPark: "TSI Bogor"
    };
    document.body.appendChild(element);

    await Promise.resolve();

    // Verify sub-fields for budgetPerPax and authority are hidden
    const subLabels = Array.from(element.shadowRoot.querySelectorAll(".sub-label"));
    const labelTexts = subLabels.map((l) => l.textContent);

    expect(labelTexts.some((t) => t.includes("Anggaran per Peserta"))).toBe(false);
    expect(labelTexts.some((t) => t.includes("Departemen PIC"))).toBe(false);
    expect(labelTexts.some((t) => t.includes("Peran dalam Keputusan"))).toBe(false);
    expect(labelTexts.some((t) => t.includes("Urgensi Booking"))).toBe(false);
  });

  it("dispatches formchange event after debounce timer expires on text input", async () => {
    const element = createElement("c-visit-qualification-form", {
      is: VisitQualificationForm
    });
    document.body.appendChild(element);

    let emittedDetail = null;
    element.addEventListener("formchange", (evt) => {
      emittedDetail = evt.detail;
    });

    await Promise.resolve();

    const summaryTextarea = element.shadowRoot.querySelector("lightning-textarea");
    summaryTextarea.dispatchEvent(
      new CustomEvent("change", {
        detail: { value: "Catatan hasil diskusi dengan direksi TSI" },
        target: { value: "Catatan hasil diskusi dengan direksi TSI" }
      })
    );

    // Before timer fires, event should not have fired yet
    expect(emittedDetail).toBeNull();

    // Fast-forward 1500ms
    jest.advanceTimersByTime(1500);

    expect(emittedDetail).not.toBeNull();
    expect(emittedDetail.meetingSummary).toBe("Catatan hasil diskusi dengan direksi TSI");
  });
});
