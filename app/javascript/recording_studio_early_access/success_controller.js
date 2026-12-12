import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static outlets = ["flat-pack--modal"]

  flatPackModalOutletConnected(outlet) {
    if (this.opened) return

    this.opened = true
    this.modal = outlet.element
    this.removeEarlierCopies(outlet.element)
    outlet.open()
  }

  disconnect() {
    const modal = this.modal
    this.modal = null
    if (!modal?.isConnected) return

    this.application
      .getControllerForElementAndIdentifier(modal, "flat-pack--modal")
      ?.close()
    modal.remove()
  }

  removeEarlierCopies(modal) {
    document.querySelectorAll(`#${modal.id}`).forEach((node) => {
      if (node !== modal) node.remove()
    })
  }
}
