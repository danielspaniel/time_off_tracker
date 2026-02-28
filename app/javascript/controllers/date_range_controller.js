import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["picker", "startDate", "endDate"]
  static values = { minDate: { type: String, default: "today" } }

  connect() {
    const startVal = this.startDateTarget.value
    const endVal = this.endDateTarget.value
    const defaultDates = (startVal && endVal) ? [startVal, endVal] : []

    this.fp = flatpickr(this.pickerTarget, {
      mode: "range",
      dateFormat: "Y-m-d",
      altInput: true,
      altFormat: "M j, Y",
      altInputClass: "form-control",
      minDate: this.minDateValue || undefined,
      defaultDate: defaultDates,
      onChange: (selectedDates) => {
        if (selectedDates.length === 2) {
          this.startDateTarget.value = this.formatDate(selectedDates[0])
          this.endDateTarget.value = this.formatDate(selectedDates[1])
        } else if (selectedDates.length === 1) {
          this.startDateTarget.value = this.formatDate(selectedDates[0])
          this.endDateTarget.value = ""
        }
      }
    })
  }

  disconnect() {
    if (this.fp) this.fp.destroy()
  }

  toggle() {
    if (this.fp) this.fp.toggle()
  }

  formatDate(date) {
    const y = date.getFullYear()
    const m = String(date.getMonth() + 1).padStart(2, "0")
    const d = String(date.getDate()).padStart(2, "0")
    return `${y}-${m}-${d}`
  }
}
