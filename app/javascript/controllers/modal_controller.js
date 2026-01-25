import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  open(event) {
    const modalId = event.currentTarget.dataset.modalTarget
    const modal = document.getElementById(modalId)
    if (modal) {
      modal.classList.remove('hidden')
      document.body.classList.add('overflow-hidden')
    }
  }

  close() {
    const modal = this.element.closest('[id^="edit-modal-"]') || this.element
    if (modal) {
      modal.classList.add('hidden')
      document.body.classList.remove('overflow-hidden')
    }
  }

  // クリックでモーダル外をクリックしたら閉じる
  clickOutside(event) {
    if (event.target === this.element) {
      this.close()
    }
  }
}
