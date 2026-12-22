import { Controller } from "@hotwired/stimulus"

// <time datetime="…" data-controller="localtime" data-localtime-style-value="time|datetime|weekday">
// Server renderuje vreme u zoni showa (Belgrade); ovde se prepisuje u lokalno vreme pregledača — tržište je
// englesko, pa „Sunday 20:00" bez zone znači pogrešan sat Amerikancu (nalaz 07.10.2026).
export default class extends Controller {
  static values = { style: { type: String, default: "datetime" } }

  connect() {
    const iso = this.element.getAttribute("datetime")
    const date = new Date(iso)
    if (isNaN(date)) return
    const styles = {
      time: { hour: "2-digit", minute: "2-digit" },
      datetime: { month: "short", day: "numeric", hour: "2-digit", minute: "2-digit" },
      weekday: { weekday: "long", hour: "2-digit", minute: "2-digit" }
    }
    const opts = styles[this.styleValue] || styles.datetime
    this.element.textContent = new Intl.DateTimeFormat(undefined, opts).format(date)
    this.element.title = date.toLocaleString()
  }
}
