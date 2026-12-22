import { Controller } from "@hotwired/stimulus"

// Meni na telefonu (< 920 px, application.css): dugme ☰ otvara spisak stavki ispod zaglavlja. Zatvara se
// klikom van menija, tasterom Esc ili izborom stavke (Turbo tada iscrta novu stranu sa zatvorenim menijem).
// Meni se zatvara i pre nego što Turbo sačuva stranu u keš (turbo:before-cache), da se posle „Nazad" ne vrati
// otvoren. Danas to stigne i `disconnect()` (Turbo snima stranu tek posle zamene), ali to je redosled u
// Turbo-u na koji se ne oslanjamo.
export default class extends Controller {
  static targets = ["nav", "button"]

  connect() {
    this.outside = (event) => { if (!this.element.contains(event.target)) this.close() }
    this.escape = (event) => {
      if (event.key === "Escape") {
        this.close()
        this.buttonTarget.focus()
      }
    }
    this.beforeCache = () => this.close()
    document.addEventListener("turbo:before-cache", this.beforeCache)
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.beforeCache)
    this.close()
  }

  toggle() {
    this.navTarget.classList.contains("is-open") ? this.close() : this.open()
  }

  open() {
    this.navTarget.classList.add("is-open")
    this.buttonTarget.setAttribute("aria-expanded", "true")
    document.addEventListener("click", this.outside)
    document.addEventListener("keydown", this.escape)
  }

  close() {
    this.navTarget.classList.remove("is-open")
    this.buttonTarget.setAttribute("aria-expanded", "false")
    document.removeEventListener("click", this.outside)
    document.removeEventListener("keydown", this.escape)
  }
}
