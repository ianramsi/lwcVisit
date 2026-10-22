import { LightningElement, api } from "lwc";

export default class LightningModal extends LightningElement {
  static open = jest.fn();
  @api size;
  @api label;
  @api
  close(result) {
    this.dispatchEvent(new CustomEvent("close", { detail: result }));
  }
}
