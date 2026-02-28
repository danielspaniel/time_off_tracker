import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["results"]
  static values = { url: String }

  connect() {
    this.debounceTimer = null
    this.observeDateChanges()
  }

  disconnect() {
    if (this.debounceTimer) clearTimeout(this.debounceTimer)
    if (this.observer) this.observer.disconnect()
  }

  observeDateChanges() {
    const form = this.element.closest("form")
    if (!form) return

    this.startField = form.querySelector("[name*='start_date']")
    this.endField = form.querySelector("[name*='end_date']")
    if (!this.startField || !this.endField) return

    this.observer = new MutationObserver(() => this.debouncedFetch())

    this.observer.observe(this.startField, { attributes: true, attributeFilter: ["value"] })
    this.observer.observe(this.endField, { attributes: true, attributeFilter: ["value"] })

    this.startField.addEventListener("change", () => this.debouncedFetch())
    this.endField.addEventListener("change", () => this.debouncedFetch())
  }

  debouncedFetch() {
    if (this.debounceTimer) clearTimeout(this.debounceTimer)
    this.debounceTimer = setTimeout(() => this.fetchAvailability(), 300)
  }

  async fetchAvailability() {
    const startDate = this.startField?.value
    const endDate = this.endField?.value
    if (!startDate || !endDate) {
      this.resultsTarget.innerHTML = ""
      return
    }

    try {
      const url = `${this.urlValue}?start_date=${startDate}&end_date=${endDate}`
      const response = await fetch(url, {
        headers: {
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content
        }
      })

      if (!response.ok) return

      const data = await response.json()
      this.renderResults(data)
    } catch (_error) {
      // Silently fail - team availability is informational
    }
  }

  renderResults(data) {
    if (data.length === 0) {
      this.resultsTarget.innerHTML = `
        <div class="alert alert-success py-2 mb-3">
          <small>No team conflicts for the selected dates.</small>
        </div>`
      return
    }

    const items = data.map(entry => {
      const badgeClass = entry.status === "Approved" ? "bg-success" : "bg-warning text-dark"
      return `<span class="badge ${badgeClass} me-1 mb-1">${entry.name} - ${entry.leave_type} (${this.formatRange(entry.start_date, entry.end_date)}, ${entry.status})</span>`
    }).join("")

    this.resultsTarget.innerHTML = `
      <div class="alert alert-info py-2 mb-3">
        <small><strong>Team members off during this period:</strong></small><br>
        ${items}
      </div>`
  }

  formatRange(start, end_) {
    const opts = { month: "short", day: "numeric" }
    const s = new Date(start + "T00:00:00").toLocaleDateString("en-US", opts)
    const e = new Date(end_ + "T00:00:00").toLocaleDateString("en-US", opts)
    return s === e ? s : `${s} - ${e}`
  }
}
