import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input"]

  connect() {
    // autofocus属性がある場合、フォーカスを当てて選択
    if (this.inputTarget.hasAttribute("autofocus")) {
      this.inputTarget.focus()
      this.inputTarget.select()
    }
  }

  submitOnEnter(event) {
    if (event.key === "Enter") {
      event.preventDefault()
      this.inputTarget.blur()
      this.inputTarget.form.requestSubmit()
    }
  }
}
