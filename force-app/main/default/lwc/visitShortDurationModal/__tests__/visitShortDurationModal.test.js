import { createElement } from "lwc";
import VisitShortDurationModal from "c/visitShortDurationModal";

describe("c-visit-short-duration-modal", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("returns confirmed false when Stay button is clicked", async () => {
    const element = createElement("c-visit-short-duration-modal", {
      is: VisitShortDurationModal
    });
    element.elapsedMinutes = 5;
    element.minDurationMinutes = 10;
    document.body.appendChild(element);

    let closeDetail = null;
    element.addEventListener("close", (evt) => {
      closeDetail = evt.detail;
    });

    await Promise.resolve();

    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const stayBtn = Array.from(buttons).find((b) => b.variant === "brand");
    expect(stayBtn).toBeDefined();
    stayBtn.click();

    await Promise.resolve();

    expect(closeDetail).not.toBeNull();
    expect(closeDetail.confirmed).toBe(false);
  });

  it("returns confirmed true when Early Exit button is clicked", async () => {
    const element = createElement("c-visit-short-duration-modal", {
      is: VisitShortDurationModal
    });
    element.elapsedMinutes = 5;
    element.minDurationMinutes = 10;
    document.body.appendChild(element);

    let closeDetail = null;
    element.addEventListener("close", (evt) => {
      closeDetail = evt.detail;
    });

    await Promise.resolve();

    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const exitBtn = Array.from(buttons).find((b) => b.variant === "neutral");
    expect(exitBtn).toBeDefined();
    exitBtn.click();

    await Promise.resolve();

    expect(closeDetail).not.toBeNull();
    expect(closeDetail.confirmed).toBe(true);
  });
});
