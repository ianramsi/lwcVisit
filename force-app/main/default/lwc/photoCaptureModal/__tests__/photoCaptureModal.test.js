import { createElement } from "lwc";
import PhotoCaptureModal from "c/photoCaptureModal";

describe("c-photo-capture-modal", () => {
  let mockContext;
  let mockToDataURL;

  beforeEach(() => {
    mockContext = {
      drawImage: jest.fn(),
      fillRect: jest.fn(),
      fillText: jest.fn(),
      measureText: jest.fn().mockReturnValue({ width: 50 }),
      font: "",
      fillStyle: "",
      textBaseline: ""
    };
    mockToDataURL = jest.fn().mockReturnValue("data:image/jpeg;base64,/9j/test");
    HTMLCanvasElement.prototype.getContext = jest.fn().mockReturnValue(mockContext);
    HTMLCanvasElement.prototype.toDataURL = mockToDataURL;

    // Mock mediaDevices.getUserMedia
    global.navigator.mediaDevices = {
      getUserMedia: jest.fn().mockResolvedValue({
        getTracks: () => [{ stop: jest.fn() }]
      })
    };
  });

  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("downscales video frame to max 1280px and exports JPEG with 0.7 quality", async () => {
    const element = createElement("c-photo-capture-modal", {
      is: PhotoCaptureModal
    });
    element.coords = { lat: -6.2, lng: 106.8, acc: 10, address: "Jakarta" };
    element.targetName = "PT Bank Central Asia Tbk";
    document.body.appendChild(element);

    await Promise.resolve();

    const video = element.shadowRoot.querySelector("video.cam__video");
    Object.defineProperty(video, "videoWidth", { value: 1920, configurable: true });
    Object.defineProperty(video, "videoHeight", { value: 1080, configurable: true });

    const buttons = element.shadowRoot.querySelectorAll("lightning-button");
    const snapBtn = Array.from(buttons).find(
      (btn) => btn.label === "c.FV_Btn_Take_Photo" || btn.variant === "brand"
    );
    expect(snapBtn).toBeDefined();
    snapBtn.click();

    await Promise.resolve();

    const canvas = element.shadowRoot.querySelector("canvas");
    expect(canvas.width).toBe(1280);
    expect(canvas.height).toBe(720);
    expect(mockToDataURL).toHaveBeenCalledWith("image/jpeg", 0.7);
    expect(mockContext.drawImage).toHaveBeenCalledWith(video, 0, 0, 1280, 720);
  });
});
