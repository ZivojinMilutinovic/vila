import { Controller } from "@hotwired/stimulus"

// Fotografije na kartici: klik na levu/desnu polovinu menja sliku, tačkice pokazuju koja je aktivna.
export default class extends Controller {
  static targets = ["photo", "dot"]

  connect() {
    this.index = 0
    this.show()
  }

  next() { this.index = (this.index + 1) % this.photoTargets.length; this.show() }
  prev() { this.index = (this.index - 1 + this.photoTargets.length) % this.photoTargets.length; this.show() }

  show() {
    this.photoTargets.forEach((el, i) => el.hidden = i !== this.index)
    this.dotTargets.forEach((el, i) => el.classList.toggle("is-active", i === this.index))
  }
}
