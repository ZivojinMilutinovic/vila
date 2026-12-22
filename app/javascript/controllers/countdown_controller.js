import { Controller } from "@hotwired/stimulus"

// Odbrojavanje do trenutka iz data-countdown-to-value (ISO 8601). Prikaz: „2d 05h 12m" / „05:12:09" ispod dana.
export default class extends Controller {
  static values = { to: String, done: { type: String, default: "now" } }

  connect() {
    this.tick()
    this.timer = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    const diff = Math.floor((new Date(this.toValue) - new Date()) / 1000)
    if (isNaN(diff)) return
    if (diff <= 0) {
      this.element.textContent = this.doneValue
      clearInterval(this.timer)
      return
    }
    const d = Math.floor(diff / 86400)
    const h = Math.floor((diff % 86400) / 3600)
    const m = Math.floor((diff % 3600) / 60)
    const s = diff % 60
    const pad = (n) => String(n).padStart(2, "0")
    this.element.textContent = d > 0 ? `${d}d ${pad(h)}h ${pad(m)}m` : `${pad(h)}:${pad(m)}:${pad(s)}`
  }
}
