import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["template", "newRow", "projectRow"]
  static values = { memberId: Number }

  add(event) {
    event.preventDefault()

    // 既に追加行がある場合は何もしない
    if (this.hasNewRowTarget) {
      this.newRowTarget.querySelector('select')?.focus()
      return
    }

    // テンプレートをクローン
    const template = this.templateTarget
    const clone = template.content.cloneNode(true)

    // 最後のプロジェクト行の後、またはメンバー行の後に追加
    if (this.hasProjectRowTarget) {
      const lastProjectRow = this.projectRowTargets[this.projectRowTargets.length - 1]
      lastProjectRow.after(clone)
    } else {
      // プロジェクトがない場合は、tbody内のメンバー行（最初のtr）の後に追加
      const memberRow = this.element.querySelector('tr')
      memberRow.after(clone)
    }

    // selectにフォーカス
    requestAnimationFrame(() => {
      if (this.hasNewRowTarget) {
        this.newRowTarget.querySelector('select')?.focus()
      }
    })
  }

  cancel(event) {
    event.preventDefault()
    if (this.hasNewRowTarget) {
      this.newRowTarget.remove()
    }
  }

  projectSelected(event) {
    const select = event.target
    if (select.value) {
      // フォームを自動送信
      select.closest('form').requestSubmit()
    }
  }
}
