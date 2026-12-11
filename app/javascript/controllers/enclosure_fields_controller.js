import SortableController from "controllers/sortable_controller"

export default class EnclosureFields extends SortableController {
  static targets = ["gridArea", "displayRadioButton"]

  connect(){
    super.connect()

    // Show grid area on page load
    this.displayRadioButtonTargets.forEach((radio) => {
      if (radio.checked) this.toggleGridTextArea(radio)
    })
  }

  displayValueChange(event) {
    this.toggleGridTextArea(event.target)
  }

  toggleGridTextArea(target) {
    const grid = target.value == "grid"
    this.gridAreaTarget.hidden = !grid

    // The grid editor needs room: the enclosure card takes the full width in grid mode.
    const wrapper = this.element.closest(".nested-form-wrapper")
    wrapper?.classList.toggle("enclosure-grid-mode", grid)
    wrapper?.classList.toggle("col-md-6", !grid)
    wrapper?.classList.toggle("col-xxl-4", !grid)
  }
}
