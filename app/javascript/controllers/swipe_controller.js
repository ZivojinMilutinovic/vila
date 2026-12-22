import { Controller } from "@hotwired/stimulus"

// Tastatura na decku: ← pass, → like. Dugmad su prava <form> (POST /swipes), ovo ih samo „pritiska".
export default class extends Controller {
  static targets = ["like", "pass"]

  connect() {
    this.onKey = (event) => {
      if (event.target.matches("input, textarea")) return
      if (event.key === "ArrowRight" && this.hasLikeTarget) this.likeTarget.click()
      if (event.key === "ArrowLeft" && this.hasPassTarget) this.passTarget.click()
    }
    document.addEventListener("keydown", this.onKey)
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKey)
  }
}
