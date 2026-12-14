import { Controller } from "@hotwired/stimulus"

// Visual editor for an enclosure's grid_areas (CSS grid-template-areas).
// The textarea stays the submitted source: the grid is parsed from it and written back to it.
// Cells hold slot keys (one per composant row), so renaming a composant keeps its placement.
const PALETTE = ["#4dabf7", "#ffa94d", "#69db7c", "#f783ac", "#b197fc",
                 "#ffd43b", "#3bc9db", "#ff8787", "#a9e34b", "#e599f7"]
const IDENT = /^-?[A-Za-z_][A-Za-z0-9_-]*$/
const ORPHAN = "orphan:"
const MAX_ROWS = 10
const MAX_COLS = 12
const HISTORY_SIZE = 50
const CHECK_ICONS = {
  ok: "bi-check-circle text-success",
  ko: "bi-exclamation-triangle text-danger",
  info: "bi-info-circle text-body-secondary",
}

export default class extends Controller {
  static targets = ["input", "editor", "invalid", "advanced", "board", "tool", "clear", "hint",
                    "eraser", "undo", "chooser", "message", "checks"]
  static values = { labels: Object }

  connect() {
    this.history = []
    this.tool = null
    this.drag = null
    this.pending = null
    this.nextKey = 0
    this.list = this.element.querySelector("[data-enclosure-fields-target~='container']")

    this.syncSlots()
    this.loadText(this.inputTarget.value)
    if (this.error) this.advancedTarget.open = true

    this.observer = new MutationObserver((mutations) => this.slotsMutated(mutations))
    this.observer.observe(this.list, { childList: true, subtree: true, attributes: true, attributeFilter: ["class"] })

    this.onInput = this.onInput.bind(this)
    this.element.addEventListener("input", this.onInput)

    this.render()
  }

  disconnect() {
    this.observer?.disconnect()
    this.element.removeEventListener("input", this.onInput)
  }

  // ----- Slots (composant rows of this enclosure) -----

  slotItems() {
    return [...this.list.querySelectorAll(":scope > li.composant")]
      .filter((li) => !li.classList.contains("d-none"))
  }

  nameInput(li) {
    return li.querySelector("input[name$='[name]']")
  }

  syncSlots() {
    this.slots = this.slotItems().map((li) => {
      if (!li.dataset.gridKey) {
        li.dataset.gridKey = `k${this.nextKey}`
        li.dataset.gridColor = PALETTE[this.nextKey % PALETTE.length]
        this.nextKey += 1
      }
      return { key: li.dataset.gridKey, li, color: li.dataset.gridColor, name: this.nameInput(li).value.trim() }
    })
  }

  slotsMutated(mutations) {
    const relevant = mutations.some((m) =>
      m.type === "childList" ? m.target === this.list : m.target.matches?.("li.composant"))
    if (!relevant) return

    this.syncSlots()
    if (this.cells && !this.error) this.dropMissingSlots()
    this.render()
  }

  // A removed composant row leaves the grid.
  dropMissingSlots() {
    const keys = new Set(this.slots.map((s) => s.key))
    let changed = false
    this.cells = this.cells.map((row) => row.map((v) => {
      if (v && !v.startsWith(ORPHAN) && !keys.has(v)) { changed = true; return null }
      return v
    }))
    if (changed) this.writeText()
  }

  slot(key) {
    return this.slots.find((s) => s.key === key)
  }

  nameOf(key) {
    if (key.startsWith(ORPHAN)) return key.slice(ORPHAN.length)
    return this.slot(key)?.name || ""
  }

  onInput(event) {
    if (event.target === this.inputTarget) return this.textChanged()

    const li = event.target.closest("li.composant")
    if (!li || event.target !== this.nameInput(li)) return

    this.syncSlots()
    // A typed name can match a name that was only in the text so far.
    if (this.cells && !this.error) {
      const slot = this.slot(li.dataset.gridKey)
      const orphan = ORPHAN + slot.name
      if (this.cells.flat().includes(orphan) && !this.cells.flat().includes(slot.key)) {
        this.cells = this.cells.map((row) => row.map((v) => (v === orphan ? slot.key : v)))
      }
      this.writeText()
    }
    this.render()
  }

  // ----- Text <-> grid -----

  parse(text) {
    const rows = text.split(/\r?\n/).map((l) => l.trim()).filter((l) => l).map((l) => l.split(/\s+/))
    if (!rows.length) return { rows: null }
    if (rows.some((r) => r.length !== rows[0].length)) {
      return { error: this.t("err_columns", { counts: rows.map((r) => r.length).join(", ") }) }
    }
    const names = [...new Set(rows.flat().filter((n) => n !== "."))]
    const bad = names.find((n) => !IDENT.test(n))
    if (bad) return { error: this.t("err_name", { name: bad }) }
    const notRect = names.find((n) => !this.isRect(rows, n))
    if (notRect) return { error: this.t("err_rect", { name: notRect }) }
    return { rows }
  }

  loadText(text) {
    const { rows, error } = this.parse(text)
    this.error = error || null
    if (error) return

    if (!rows) {
      this.cells = [Array(Math.max(this.slots.length, 1)).fill(null)]
      return
    }
    this.cells = rows.map((r) => r.map((n) => {
      if (n === ".") return null
      return this.slots.find((s) => s.name === n)?.key || ORPHAN + n
    }))
  }

  toText() {
    const names = this.cells.map((r) => r.map((v) => (v && this.nameOf(v)) || "."))
    const widths = names[0].map((_, c) => Math.max(...names.map((r) => r[c].length)))
    return names.map((r) => r.map((n, c) => (c === r.length - 1 ? n : n.padEnd(widths[c]))).join(" ")).join("\n")
  }

  // Vertical and horizontal enclosures keep their grid_areas untouched.
  writeText() {
    if (!this.element.closest(".enclosure-grid-mode")) return
    this.inputTarget.value = this.toText()
  }

  textChanged() {
    const before = this.snapshot()
    this.loadText(this.inputTarget.value)
    if (!this.error && before.cells) this.pushHistory(before)
    this.pending = null
    this.render()
  }

  // ----- Grid geometry -----

  cellsOf(cells, value) {
    const out = []
    cells.forEach((row, r) => row.forEach((v, c) => { if (v === value) out.push([r, c]) }))
    return out
  }

  bbox(list) {
    const rs = list.map((p) => p[0])
    const cs = list.map((p) => p[1])
    return { r1: Math.min(...rs), r2: Math.max(...rs), c1: Math.min(...cs), c2: Math.max(...cs) }
  }

  isRect(cells, value) {
    const list = this.cellsOf(cells, value)
    if (!list.length) return true
    const b = this.bbox(list)
    return list.length === (b.r2 - b.r1 + 1) * (b.c2 - b.c1 + 1)
  }

  isEmpty(rect) {
    return this.cells.slice(rect.r1, rect.r2 + 1).every((row) => row.slice(rect.c1, rect.c2 + 1).every((v) => !v))
  }

  get rows() { return this.cells.length }
  get cols() { return this.cells[0].length }

  // ----- Edits -----

  snapshot() {
    return { cells: this.cells && this.cells.map((r) => r.slice()) }
  }

  pushHistory(state = this.snapshot()) {
    this.history = this.history.concat([state]).slice(-HISTORY_SIZE)
  }

  commit(cells, message) {
    this.pushHistory()
    this.cells = cells
    this.pending = null
    this.message = message
    this.writeText()
    this.render()
  }

  names(keys) {
    return keys.map((k) => this.nameOf(k)).join(", ")
  }

  paint(rect, key, placedMessage = null) {
    const cells = this.cells.map((r) => r.map((v) => (v === key ? null : v)))
    const covered = new Set()
    for (let r = rect.r1; r <= rect.r2; r++) {
      for (let c = rect.c1; c <= rect.c2; c++) {
        if (cells[r][c] && cells[r][c] !== key) covered.add(cells[r][c])
        cells[r][c] = key
      }
    }
    covered.forEach((k) => this.clearKey(cells, k))
    let message = placedMessage || this.t("msg_placed", { name: this.nameOf(key) })
    if (covered.size) message += ` ${this.t("msg_covered", { names: this.names([...covered]) })}`
    this.commit(cells, message)
  }

  erase(rect) {
    const cells = this.cells.map((r) => r.slice())
    const touched = new Set()
    for (let r = rect.r1; r <= rect.r2; r++) {
      for (let c = rect.c1; c <= rect.c2; c++) {
        if (cells[r][c]) touched.add(cells[r][c])
        cells[r][c] = null
      }
    }
    const broken = [...touched].filter((k) => !this.isRect(cells, k))
    broken.forEach((k) => this.clearKey(cells, k))
    let message = this.t("msg_erased")
    if (broken.length) message += ` ${this.t("msg_not_rect", { names: this.names(broken) })}`
    this.commit(cells, message)
  }

  clearKey(cells, key) {
    cells.forEach((row, r) => row.forEach((v, c) => { if (v === key) cells[r][c] = null }))
  }

  lostKeys(before, after) {
    const remaining = new Set(after.flat())
    return [...new Set(before.flat().filter((v) => v && !remaining.has(v)))]
  }

  withLost(message, before, after) {
    const lost = this.lostKeys(before, after)
    return lost.length ? `${message} ${this.t("msg_to_place", { names: this.names(lost) })}` : message
  }

  insertColumn({ params: { index } }) {
    if (this.cols >= MAX_COLS) return
    // A column inserted inside an area widens it, so areas stay rectangles.
    const cells = this.cells.map((row) => {
      const value = index > 0 && index < row.length && row[index - 1] === row[index] ? row[index] : null
      const copy = row.slice()
      copy.splice(index, 0, value)
      return copy
    })
    this.commit(cells, this.t("msg_column_inserted", { n: index + 1 }))
  }

  removeColumn({ params: { index } }) {
    if (this.cols <= 1) return
    const cells = this.cells.map((row) => row.filter((_, c) => c !== index))
    this.commit(cells, this.withLost(this.t("msg_column_removed", { n: index + 1 }), this.cells, cells))
  }

  insertRow({ params: { index } }) {
    if (this.rows >= MAX_ROWS) return
    const row = this.cells[0].map((_, c) =>
      (index > 0 && index < this.rows && this.cells[index - 1][c] === this.cells[index][c] ? this.cells[index][c] : null))
    const cells = this.cells.map((r) => r.slice())
    cells.splice(index, 0, row)
    this.commit(cells, this.t("msg_row_inserted", { n: index + 1 }))
  }

  removeRow({ params: { index } }) {
    if (this.rows <= 1) return
    const cells = this.cells.filter((_, r) => r !== index).map((r) => r.slice())
    this.commit(cells, this.withLost(this.t("msg_row_removed", { n: index + 1 }), this.cells, cells))
  }

  undo() {
    const last = this.history.pop()
    if (!last) return
    this.cells = last.cells
    this.pending = null
    this.dropMissingSlots()
    this.message = this.t("msg_undone")
    this.writeText()
    this.render()
  }

  // ----- Tools -----

  pick(event) {
    const li = event.currentTarget.closest("li.composant")
    const slot = this.slot(li?.dataset.gridKey)
    if (!slot) return
    if (!slot.name) {
      this.message = this.t("msg_name_first")
    } else {
      this.tool = this.tool === slot.key ? null : slot.key
      this.message = null
    }
    this.pending = null
    this.render()
  }

  toggleEraser() {
    this.tool = this.tool === "eraser" ? null : "eraser"
    this.pending = null
    this.render()
  }

  clearTool() {
    this.tool = null
    this.pending = null
    this.render()
  }

  assign({ params: { key } }) {
    if (this.pending && this.slot(key)) this.paint(this.pending, key)
  }

  cancelPending() {
    this.pending = null
    this.render()
  }

  pendingNameChanged(event) {
    this.pendingName = event.target.value
  }

  createSlot(event) {
    event.preventDefault() // Enter in the name field must not submit the modele form
    if (!this.pending) return

    const name = (this.pendingName || "").trim()
    this.pendingError = this.newSlotError(name)
    if (this.pendingError) {
      this.renderChooser()
      this.chooserTarget.querySelector("input")?.focus()
      return
    }

    const li = this.addComposant(name)
    if (!li) return
    this.syncSlots()
    this.pendingName = ""
    this.paint(this.pending, li.dataset.gridKey, this.t("msg_created", { name }))
  }

  newSlotError(name) {
    if (!name) return this.t("err_new_slot_empty")
    if (!IDENT.test(name)) return this.t("err_new_slot_invalid")
    if (this.slots.some((s) => s.name === name)) return this.t("err_new_slot_taken")
    return null
  }

  // Goes through the enclosure's nested form, so the composant is saved like one added by hand
  addComposant(name) {
    const form = this.element.closest("[data-controller~='nested-form']")
    const nestedForm = form && this.application.getControllerForElementAndIdentifier(form, "nested-form")
    if (!nestedForm) return null

    nestedForm.add(new Event("click"))
    const li = this.slotItems().at(-1)
    this.nameInput(li).value = name
    return li
  }

  // ----- Pointer drawing -----

  cellFromPoint(event) {
    const el = document.elementFromPoint(event.clientX, event.clientY)?.closest("[data-r]")
    if (!el || !this.boardTarget.contains(el)) return null
    return { r: Number(el.dataset.r), c: Number(el.dataset.c) }
  }

  rectOf(d) {
    return { r1: Math.min(d.r0, d.r), r2: Math.max(d.r0, d.r), c1: Math.min(d.c0, d.c), c2: Math.max(d.c0, d.c) }
  }

  pointerDown(event) {
    if (event.button > 0 || !event.target.closest("[data-r]")) return
    const p = this.cellFromPoint(event)
    if (!p) return
    event.preventDefault()
    this.boardTarget.setPointerCapture?.(event.pointerId)
    this.drag = { r0: p.r, c0: p.c, r: p.r, c: p.c }
    this.pending = null
    this.renderChooser()
    this.renderSelection()
  }

  pointerMove(event) {
    if (!this.drag) return
    const p = this.cellFromPoint(event)
    if (!p || (p.r === this.drag.r && p.c === this.drag.c)) return
    this.drag = { ...this.drag, r: p.r, c: p.c }
    this.renderSelection()
  }

  pointerUp() {
    if (!this.drag) return
    const rect = this.rectOf(this.drag)
    this.drag = null
    // Nothing to erase there: the user most likely wants to place a slot instead
    if (this.tool === "eraser" && this.isEmpty(rect)) this.tool = null
    const slot = this.tool && this.tool !== "eraser" ? this.slot(this.tool) : null

    if (this.tool === "eraser") this.erase(rect)
    else if (slot?.name) this.paint(rect, slot.key)
    else {
      this.pending = rect
      this.pendingName = ""
      this.pendingError = null
      this.message = null
      this.render()
    }
  }

  pointerCancel() {
    this.drag = null
    this.renderSelection()
  }

  // ----- Rendering -----

  t(key, vars = {}) {
    const text = this.labelsValue[key] || key
    return text.replace(/%\{(\w+)\}/g, (_, name) => vars[name] ?? "")
  }

  el(tag, attrs = {}, text = null) {
    const node = document.createElement(tag)
    Object.entries(attrs).forEach(([k, v]) => {
      if (k === "className") node.className = v
      else if (k === "style") Object.entries(v).forEach(([p, val]) => node.style.setProperty(p, val))
      else node.setAttribute(k, v)
    })
    if (text !== null) node.textContent = text
    return node
  }

  icon(classes) {
    return this.el("span", { className: `bi ${classes}`, "aria-hidden": "true" })
  }

  render() {
    if (this.tool && this.tool !== "eraser" && !this.slot(this.tool)?.name) this.tool = null

    this.editorTarget.hidden = !!this.error
    this.invalidTarget.hidden = !this.error
    this.invalidTarget.textContent = this.error ? this.t("invalid", { error: this.error }) : ""

    this.renderSlots()
    if (this.error) return

    this.renderToolbar()
    this.renderBoard()
    this.renderChooser()
    this.messageTarget.hidden = !this.message
    this.messageTarget.replaceChildren(...(this.message ? [this.icon("bi-info-circle me-1"), this.message] : []))
    this.renderChecks()
  }

  renderSlots() {
    const placed = new Set(this.error ? [] : this.cells.flat())
    this.slots.forEach((s) => {
      const active = this.tool === s.key
      s.li.style.setProperty("--slot-color", s.color)
      s.li.dataset.gridActive = active
      const swatch = s.li.querySelector(".grid-editor-swatch")
      const status = s.li.querySelector(".grid-editor-status")
      if (swatch) {
        swatch.setAttribute("aria-pressed", active)
        swatch.setAttribute("aria-label", this.t("pick_slot", { name: s.name || "?" }))
        swatch.title = swatch.getAttribute("aria-label")
      }
      if (status) status.hidden = !!this.error || placed.has(s.key)
    })
  }

  renderToolbar() {
    const slot = this.tool && this.tool !== "eraser" ? this.slot(this.tool) : null
    this.toolTarget.textContent = this.tool === "eraser" ? this.t("eraser") : slot ? slot.name : this.t("no_tool")
    this.toolTarget.style.setProperty("--slot-color", slot ? slot.color : "")
    this.toolTarget.dataset.tool = this.tool === "eraser" ? "eraser" : slot ? "slot" : "none"
    this.clearTarget.hidden = !this.tool
    this.eraserTarget.setAttribute("aria-pressed", this.tool === "eraser")
    this.eraserTarget.classList.toggle("active", this.tool === "eraser")
    this.undoTarget.disabled = this.history.length === 0

    // A hint only explains the active tool
    let hint = ""
    if (this.tool === "eraser") hint = this.t("hint_eraser")
    else if (slot) hint = this.t("hint_slot", { name: slot.name })
    this.hintTarget.textContent = hint
    this.hintTarget.hidden = !hint
  }

  iconButton(action, index, label, symbol, disabled) {
    const button = this.el("button", {
      type: "button",
      className: "btn btn-sm border-0 text-body-secondary grid-editor-icon",
      "data-action": `grid-editor#${action}`,
      "data-grid-editor-index-param": index,
      "aria-label": label,
      title: label,
    })
    button.append(this.icon(symbol))
    button.disabled = disabled
    return button
  }

  renderBoard() {
    const R = this.rows
    const C = this.cols
    const board = this.boardTarget
    board.style.setProperty("grid-template-columns", `4.75rem repeat(${C}, minmax(0, 1fr)) 2.5rem`)
    board.style.setProperty("grid-template-rows", `minmax(2.25rem, auto) repeat(${R}, 3.5rem) 2.25rem`)
    board.replaceChildren()

    for (let c = 0; c < C; c++) {
      const head = this.el("div", { className: "grid-editor-head grid-editor-col-head", style: { "grid-row": "1", "grid-column": `${c + 2}` } })
      const content = this.el("div", { className: "grid-editor-col-head-content" })
      content.append(
        this.iconButton("insertColumn", c, this.t("insert_column", { n: c + 1 }), "bi-plus", C >= MAX_COLS),
        this.el("span", { className: "grid-editor-col-label" }, this.t("column", { n: c + 1 })),
        this.iconButton("removeColumn", c, this.t("remove_column", { n: c + 1 }), "bi-x", C <= 1),
      )
      head.append(content)
      board.append(head)
    }
    const addColumn = this.iconButton("insertColumn", C, this.t("add_column"), "bi-plus-lg", C >= MAX_COLS)
    addColumn.className = "btn btn-sm border-dashed border-success-subtle link-success grid-editor-add"
    // Spans the cell rows, like the add-row button spans the cell columns
    addColumn.style.setProperty("grid-row", `2 / ${R + 2}`)
    addColumn.style.setProperty("grid-column", `${C + 2}`)
    board.append(addColumn)

    for (let r = 0; r < R; r++) {
      const head = this.el("div", { className: "grid-editor-head grid-editor-row-head", style: { "grid-row": `${r + 2}`, "grid-column": "1" } })
      const buttons = this.el("span", { className: "d-flex gap-1" })
      buttons.append(
        this.iconButton("insertRow", r, this.t("insert_row", { n: r + 1 }), "bi-plus", R >= MAX_ROWS),
        this.iconButton("removeRow", r, this.t("remove_row", { n: r + 1 }), "bi-x", R <= 1),
      )
      head.append(this.el("span", {}, this.t("row", { n: r + 1 })), buttons)
      board.append(head)

      for (let c = 0; c < C; c++) {
        board.append(this.el("div", {
          className: "grid-editor-cell",
          "data-r": r,
          "data-c": c,
          style: { "grid-row": `${r + 2}`, "grid-column": `${c + 2}` },
        }))
      }
    }

    const addRow = this.el("button", {
      type: "button",
      className: "btn btn-sm border-dashed border-success-subtle link-success grid-editor-add",
      "data-action": "grid-editor#insertRow",
      "data-grid-editor-index-param": R,
      style: { "grid-row": `${R + 2}`, "grid-column": `2 / ${C + 2}` },
    })
    addRow.append(this.icon("bi-plus-lg me-1"), this.t("add_row"))
    addRow.disabled = R >= MAX_ROWS
    board.append(addRow)

    new Set(this.cells.flat().filter(Boolean)).forEach((key) => {
      const b = this.bbox(this.cellsOf(this.cells, key))
      const slot = this.slot(key)
      const area = this.el("div", {
        className: "grid-editor-area",
        style: {
          "grid-row": `${b.r1 + 2} / ${b.r2 + 3}`,
          "grid-column": `${b.c1 + 2} / ${b.c2 + 3}`,
          "--slot-color": slot ? slot.color : "var(--bs-secondary)",
        },
      })
      if (!slot) area.classList.add("is-orphan")
      if (this.tool === key) area.classList.add("is-active")
      area.append(this.el("span", {}, this.nameOf(key) || "?"))
      board.append(area)
    })

    this.selection = this.el("div", { className: "grid-editor-selection", hidden: "" })
    board.append(this.selection)
    this.renderSelection()
  }

  renderSelection() {
    if (!this.selection) return
    const rect = this.drag ? this.rectOf(this.drag) : this.pending
    this.selection.hidden = !rect
    if (!rect) return
    const slot = this.tool && this.tool !== "eraser" ? this.slot(this.tool) : null
    this.selection.dataset.tool = this.tool === "eraser" ? "eraser" : slot ? "slot" : "none"
    this.selection.style.setProperty("--slot-color", slot ? slot.color : "")
    this.selection.style.setProperty("grid-row", `${rect.r1 + 2} / ${rect.r2 + 3}`)
    this.selection.style.setProperty("grid-column", `${rect.c1 + 2} / ${rect.c2 + 3}`)
  }

  renderChooser() {
    const chooser = this.chooserTarget
    chooser.hidden = !this.pending
    chooser.replaceChildren()
    if (!this.pending) return

    const body = this.el("div", { className: "card-body" })
    chooser.append(body)
    const h = this.pending.r2 - this.pending.r1 + 1
    const w = this.pending.c2 - this.pending.c1 + 1
    body.append(this.el("div", { className: "fw-semibold mb-2" }, this.t("choose_slot", { size: `${h} × ${w}` })))
    const buttons = this.el("div", { className: "d-flex flex-wrap gap-2" })
    const named = this.slots.filter((s) => s.name)
    named.forEach((s) => {
      const button = this.el("button", {
        type: "button",
        className: "btn btn-sm grid-editor-choice",
        "data-action": "grid-editor#assign",
        "data-grid-editor-key-param": s.key,
        style: { "--slot-color": s.color },
      }, s.name)
      buttons.append(button)
    })
    // The new slot field and its button wrap together, after the existing slots
    const create = this.el("div", { className: `d-flex align-items-center gap-2${named.length ? " ms-2" : ""}` })
    const input = this.el("input", {
      type: "text",
      className: "form-control form-control-sm grid-editor-new-slot",
      placeholder: this.t("new_slot"),
      "aria-label": this.t("new_slot"),
      "data-action": "input->grid-editor#pendingNameChanged keydown.enter->grid-editor#createSlot",
    })
    input.value = this.pendingName || ""
    if (this.pendingError) input.classList.add("is-invalid")
    const createButton = this.el("button", {
      type: "button",
      className: "btn btn-sm btn-outline-success",
      "data-action": "grid-editor#createSlot",
    })
    createButton.append(this.icon("bi-plus-lg me-1"), this.t("create_slot"))
    // "or" only makes sense after existing slots to choose from
    if (named.length) create.append(this.el("span", { className: "text-body-secondary" }, this.t("or")))
    create.append(input, createButton)

    const cancel = this.el("button", {
      type: "button",
      className: "btn btn-sm btn-outline-secondary ms-auto",
      "data-action": "grid-editor#cancelPending",
    }, this.t("cancel"))
    buttons.append(create, cancel)
    body.append(buttons)

    if (this.pendingError) body.append(this.el("div", { className: "invalid-feedback d-block" }, this.pendingError))
  }

  renderChecks() {
    const keys = new Set(this.cells.flat().filter(Boolean))
    const unplaced = this.slots.filter((s) => s.name && !keys.has(s.key))
    const counts = this.slots.reduce((acc, s) => acc.set(s.name, (acc.get(s.name) || 0) + 1), new Map())
    const invalid = this.slots.filter((s) => s.name && (!IDENT.test(s.name) || counts.get(s.name) > 1))
    const unnamed = [...keys].filter((k) => !k.startsWith(ORPHAN) && !this.nameOf(k))
    const orphans = [...keys].filter((k) => k.startsWith(ORPHAN))
    const empty = this.cells.flat().filter((v) => !v).length

    const checks = [
      [true, this.t("check_size", { rows: this.rows, cols: this.cols })],
      unplaced.length ? [false, this.t("check_unplaced", { names: unplaced.map((s) => s.name).join(", ") })]
                      : [true, this.t("check_all_placed")],
      invalid.length ? [false, this.t("check_invalid_names", { names: invalid.map((s) => s.name).join(", ") })] : null,
      unnamed.length ? [false, this.t("check_unnamed")] : null,
      orphans.length ? [false, this.t("check_orphans", { names: this.names(orphans) })] : null,
      [null, empty ? this.t("check_empty", { count: empty }) : this.t("check_no_empty")],
    ].filter(Boolean)

    this.checksTarget.replaceChildren(...checks.map(([ok, text]) => {
      const state = ok === true ? "ok" : ok === false ? "ko" : "info"
      const item = this.el("li", { className: `grid-editor-check is-${state}` })
      item.append(this.icon(`${CHECK_ICONS[state]} me-2`), text)
      return item
    }))
  }
}
