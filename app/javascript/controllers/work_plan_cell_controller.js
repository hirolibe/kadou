import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input"]

  connect() {
    this.inputTarget.addEventListener("keydown", this.handleKeydown.bind(this))
  }

  disconnect() {
    this.inputTarget.removeEventListener("keydown", this.handleKeydown.bind(this))
  }

  handleKeydown(event) {
    if (event.key === "Enter") {
      event.preventDefault()
      const input = this.inputTarget
      const frameId = this.element.closest("turbo-frame")?.id

      input.form.requestSubmit()

      if (frameId) {
        // Turbo Frame更新後に同じセルの入力欄にフォーカスを戻す
        document.addEventListener("turbo:frame-load", (e) => {
          if (e.target.id === frameId) {
            const newInput = e.target.querySelector("input[type='number']")
            if (newInput) {
              newInput.focus()
              newInput.select()
            }
          }
        }, { once: true })
      }
    }
  }
}
