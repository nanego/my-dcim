import { Controller } from "@hotwired/stimulus"
import Sortable from "sortablejs"

export default class SortableController extends Controller {
  static targets = ["container"]
  static values = {
    handleSelector: { type: String, default: ".ui-sortable-handle" },
  }

  connect() {
    this.sortable = Sortable.create(this.containerTarget, {
      animation: 150,
      draggable: ">[data-sortable-item]",
      onEnd: this.reorder.bind(this),
      handle: this.handleSelectorValue,
    })
  }

  reorder() {
    this.containerTarget.querySelectorAll(":scope > [data-sortable-item]").forEach((item, index) => {
      const positionField = item.querySelector(":scope > [data-sortable-field]")
      positionField.value = index + 1
    })
  }
}
