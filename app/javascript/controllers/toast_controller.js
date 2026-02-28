import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["item"]

  connect() {
    this.itemTargets.forEach(el => {
      const autoHide = el.dataset.toastAutoHide !== "false"
      const toast = new bootstrap.Toast(el, { autohide: autoHide, delay: 4000 })
      toast.show()
    })
  }
}
