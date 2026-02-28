import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { eventsUrl: String }
  static storageKeyPrefix = "time-off-calendar"

  connect() {
    const savedView = this.readStorage("view")
    const savedDate = this.readStorage("date")

    this.calendar = new FullCalendar.Calendar(this.element, {
      initialView: savedView || "dayGridMonth",
      initialDate: savedDate || undefined,
      headerToolbar: {
        left: "prev,next today",
        center: "title",
        right: "multiMonthYear,dayGridMonth,timeGridWeek"
      },
      events: {
        url: this.eventsUrlValue,
        failure: () => alert("Failed to load calendar events.")
      },
      eventClick: (info) => {
        info.jsEvent.preventDefault()
        if (info.event.url) window.location.href = info.event.url
      },
      height: "auto",
      navLinks: false,
      dayMaxEvents: 3,
      eventDisplay: "block",
      datesSet: (info) => {
        this.writeStorage("view", info.view.type)
        this.writeStorage("date", this.formatDate(info.view.calendar.getDate()))
      }
    })
    this.calendar.render()
  }

  disconnect() {
    if (this.calendar) {
      this.calendar.destroy()
      this.calendar = null
    }
  }

  readStorage(key) {
    try {
      return window.localStorage.getItem(`${this.constructor.storageKeyPrefix}:${key}`)
    } catch (_error) {
      return null
    }
  }

  writeStorage(key, value) {
    try {
      window.localStorage.setItem(`${this.constructor.storageKeyPrefix}:${key}`, value)
    } catch (_error) {
      // Ignore storage failures (e.g., disabled storage/private mode)
    }
  }

  formatDate(date) {
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, "0")
    const day = String(date.getDate()).padStart(2, "0")
    return `${year}-${month}-${day}`
  }
}
