import { createElement } from "lwc";
import SignaturePadModal from "c/signaturePadModal";

describe("c-signature-pad-modal", () => {
  let mockContext;
  let mockToDataURL;

  beforeEach(() => {
    mockContext = {
      beginPath: jest.fn(),
      moveTo: jest.fn(),
      lineTo: jest.fn(),
      stroke: jest.fn(),
      closePath: jest.fn(),
      clearRect: jest.fn(),
      save: jest.fn(),
      restore: jest.fn(),
      fillText: jest.fn(),
      lineWidth: 2.5,
      lineCap: "round",
      strokeStyle: "#11532F"
    };
    mockToDataURL = jest.fn().mockReturnValue("data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAA");
    HTMLCanvasElement.prototype.getContext = jest.fn().mockReturnValue(mockContext);
    HTMLCanvasElement.prototype.toDataURL = mockToDataURL;
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("shows error when signer name is missing", async () => {
    const element = createElement("c-signature-pad-modal", {
      is: SignaturePadModal
    });
    element.signerName = "";
    document.body.appendChild(element);

    await Promise.resolve();

    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const saveBtn = Array.from(buttons).find((b) => b.variant === "brand");
    expect(saveBtn).toBeDefined();
    saveBtn.click();

    await Promise.resolve();

    const errorDiv = element.shadowRoot.querySelector(".error-message");
    expect(errorDiv).not.toBeNull();
    expect(errorDiv.textContent.trim().length).toBeGreaterThan(0);
  });

  it("shows error when canvas is blank", async () => {
    const element = createElement("c-signature-pad-modal", {
      is: SignaturePadModal
    });
    element.signerName = "Hendrawan";
    document.body.appendChild(element);

    await Promise.resolve();

    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const saveBtn = Array.from(buttons).find((b) => b.variant === "brand");
    expect(saveBtn).toBeDefined();
    saveBtn.click();

    await Promise.resolve();

    const errorDiv = element.shadowRoot.querySelector(".error-message");
    expect(errorDiv).not.toBeNull();
    expect(errorDiv.textContent.trim().length).toBeGreaterThan(0);
  });

  it("returns correct payload shape on successful signature", async () => {
    const element = createElement("c-signature-pad-modal", {
      is: SignaturePadModal
    });
    element.signerName = "Hendrawan";
    element.targetName = "PT Bank Central Asia Tbk";
    element.coords = { lat: -6.2, lng: 106.8, acc: 15 };
    document.body.appendChild(element);

    await Promise.resolve();

    let closePayload = null;
    element.addEventListener("close", (evt) => {
      closePayload = evt.detail;
    });

    // Simulate drawing
    const canvas = element.shadowRoot.querySelector("canvas");
    canvas.dispatchEvent(new MouseEvent("mousedown", { clientX: 20, clientY: 20, bubbles: true }));
    canvas.dispatchEvent(new MouseEvent("mousemove", { clientX: 40, clientY: 40, bubbles: true }));
    canvas.dispatchEvent(new MouseEvent("mouseup", { clientX: 40, clientY: 40, bubbles: true }));

    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const saveBtn = Array.from(buttons).find((b) => b.variant === "brand");
    expect(saveBtn).toBeDefined();
    saveBtn.click();

    await Promise.resolve();

    expect(closePayload).not.toBeNull();
    expect(closePayload.confirmed).toBe(true);
    expect(closePayload.signerName).toBe("Hendrawan");
    expect(closePayload.dataUrl).toBe("data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAA");
    expect(closePayload.fileName).toMatch(/^Signature_\d+\.png$/);
  });
});
