import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    // don't update name input value if not new record
    if (this.element.dataset.newRecord !== "true") return

    this.fillNameInput()
    this.fillCircuitSelect()
  }

  fillNameInput() {
    const nameInput = this.nameInput()

    // don't update name input if value not empty
    if (nameInput.value) return

    const maxName = this.maxName()

    nameInput.value = maxName + 1
  }

  fillCircuitSelect() {
    const circuitSelect = this.circuitSelect(this.element)

    // don't update circuit select if value not empty
    if (circuitSelect.value) return

    const prevSelect = this.previousSelect()
    circuitSelect.value = prevSelect ? prevSelect.value : circuitSelect.options[1].value
  }

  /**
   * return the current socket name input
   * @returns {HTMLInputElement} the name input
   */
  nameInput() {
    return this.nameInputsOf(this.element)[0]
  }

  /**
   * @returns {number} the max socket name in the current block
   */
  maxName() {
    const allNameInputs = this.allNameInputs()
    return allNameInputs.reduce(function (prev, input) {
        if (isNaN(input.value)) return prev

        return Math.max(prev, Number(input.value))
      },
      0,
    )
  }

  /**
   * get all name inputs from the current block
   * @returns {HTMLInputElement[]} all name inputs
   */
  allNameInputs() {
    const ul = this.element.closest("ul")
    return this.nameInputsOf(ul)
  }

  /**
   * get name inputs in the element
   * @param {HTMLElement} element
   * @returns {HTMLInputElement[]}
   */
  nameInputsOf(element) {
    return [...element.querySelector("input[type=\"text\"][name$=\"name]\"]")]
  }

  /**
   * return the current socket circuit select
   * @returns {HTMLSelectElement} the circuit select
   */
  circuitSelect(element) {
    return element.querySelector("select[name$='port_type_id]']")
  }

  /**
   * return the the previous socket circuit select
   * @returns {HTMLSelectElement} the circuit select
   */
  previousSelect() {
    let prevSibling = this.element.previousElementSibling

    if (!prevSibling) return prevSibling
    if (prevSibling.tagName !== "LI") prevSibling = prevSibling.previousElementSibling

    return this.circuitSelect(prevSibling)
  }
}
