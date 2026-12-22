import { Controller } from "@hotwired/stimulus"

// Chat: lista poruka uvek skrolovana na dno (i kad Turbo Stream doda novu), forma se prazni posle slanja,
// Enter šalje (Shift+Enter = nov red). Indikator „kuca…" menja server (Turbo Stream replace #typing).
export default class extends Controller {
  static targets = ["messages", "input"]

  connect() {
    this.scrollToBottom()
    this.observer = new MutationObserver(() => this.scrollToBottom())
    this.observer.observe(this.messagesTarget, { childList: true })
  }

  disconnect() {
    this.observer?.disconnect()
  }

  scrollToBottom() {
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }

  keydown(event) {
    if (event.key === "Enter" && !event.shiftKey) {
      event.preventDefault()
      event.target.form?.requestSubmit()
    }
  }

  // turbo:submit-end: forma je poslata; polje se prazni samo kad je server prihvatio poruku (2xx)
  sent(event) {
    if (event.detail?.success && this.hasInputTarget) {
      this.inputTarget.value = ""
      this.inputTarget.focus()
    }
  }
}
