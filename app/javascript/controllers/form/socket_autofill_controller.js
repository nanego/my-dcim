import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { portTypeDefault: String, circuitDefault: String }

  connect() {
    this.setFields({
      name: this.maxName() + 1,
      port_type_id: this.previousValueOf("port_type_id") || this.portTypeDefaultValue,
      circuit_id: this.previousValueOf("circuit_id") || this.circuitDefaultValue,
    })
  }

  /**
   * set fields of the current with values
   * @param {Record<string, string>} fields
   */
  setFields(fields) {
    for (const [id, value] of Object.entries(fields)) {
      const input = this.inputFor(id)
      if (input.value) continue

      input.value = value
    }
  }

  /**
   * @returns {number} the max socket name in the current block
   */
  maxName() {
    const ul = this.element.closest("ul")
    let max = 0

    ul.querySelectorAll("input[type='text'][name$='name]']").forEach(input => {
      if (isNaN(input.value)) return
      max = Math.max(max, Number(input.value))
    })

    return max
  }

  /**
   * get the the previous value an id
   * @param {string} id the input or select id
   * @returns {HTMLLIElement} the the previous value of the id
   */
  previousValueOf(id) {
    let prevListItem = this.element.previousElementSibling

    if (!prevListItem) return null
    if (prevListItem.tagName !== "LI") prevListItem = prevListItem.previousElementSibling

    const prevInput = this.inputFor(id, prevListItem)
    return prevInput.value
  }

  /**
   * get the value of
   * @param {string} id the input or select id
   * @param {HTMLElement?} parentOpt the element to search in (optionnal)
   * @returns the input or select found
   */
  inputFor(id, parentOpt) {
    const parent = parentOpt || this.element
    const input = parent.querySelector(`input[name$='${id}]'], select[name$='${id}]']`)
    return input
  }
}
