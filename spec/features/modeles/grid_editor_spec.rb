# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Modeles::GridEditor", :js do
  let(:user) { users(:admin) }
  let(:modele) { modeles(:one) }
  let(:enclosure) { enclosures(:grid) }

  def editor_t(key, **) = I18n.t("modeles.enclosure_fields.grid_editor.#{key}", locale: user.locale, **)

  def grid_card = find(".enclosure-grid-mode")

  def open_advanced_mode
    within(grid_card) { find("summary", text: editor_t(:advanced)).click }
  end

  before do
    sign_in user
    visit edit_modele_path(modele)
  end

  it "shows the saved grid" do
    within(grid_card) do
      expect(page).to have_css(".grid-editor-area", text: "SL5")
    end
  end

  it "places a new slot by clicking its swatch then a cell", :aggregate_failures do
    within(grid_card) do
      find("button[aria-label='#{editor_t(:add_column)}']").click
      click_on I18n.t("modeles.enclosure_fields.add_slot", locale: user.locale)
      all("li.composant input[type='text']").last.fill_in(with: "SL6")
      all(".grid-editor-swatch").last.click
      find(".grid-editor-cell[data-r='0'][data-c='1']").click

      expect(page).to have_css(".grid-editor-area", text: "SL6")
      expect(page).to have_css(".grid-editor-check.is-ok", text: editor_t(:check_all_placed))
    end

    click_on I18n.t("helpers.submit.update", model: Modele.model_name.human(locale: user.locale), locale: user.locale)

    expect(page).to have_no_css(".enclosure-grid-mode")
    expect(enclosure.reload.grid_areas).to eq("SL5 SL6")
    expect(enclosure.composants.pluck(:name)).to contain_exactly("SL5", "SL6")
  end

  it "flags only the slots that are not placed yet", :aggregate_failures do
    within(grid_card) do
      expect(page).to have_no_css(".grid-editor-status")

      find("button[aria-label='#{editor_t(:add_column)}']").click
      click_on I18n.t("modeles.enclosure_fields.add_slot", locale: user.locale)
      all("li.composant input[type='text']").last.fill_in(with: "SL6")
      expect(page).to have_css(".grid-editor-status", text: editor_t(:unplaced), count: 1)

      all(".grid-editor-swatch").last.click
      find(".grid-editor-cell[data-r='0'][data-c='1']").click
      expect(page).to have_no_css(".grid-editor-status")
    end
  end

  it "does not flag slots outside of the grid display", :aggregate_failures do
    within(grid_card) do
      click_on I18n.t("modeles.enclosure_fields.add_slot", locale: user.locale)
      expect(page).to have_css(".grid-editor-status", count: 1)

      find("label", text: Enclosure.human_attribute_name("display.vertical", locale: user.locale)).click
    end

    expect(page).to have_no_css(".grid-editor-status")
  end

  it "shows the eraser as active while it is selected", :aggregate_failures do
    within(grid_card) do
      click_on editor_t(:eraser)
      expect(page).to have_css("button.active[aria-pressed='true']", text: editor_t(:eraser))

      click_on editor_t(:eraser)
      expect(page).to have_css("button[aria-pressed='false']:not(.active)", text: editor_t(:eraser))
    end
  end

  it "erases a placed slot and keeps the eraser selected", :aggregate_failures do
    within(grid_card) do
      click_on editor_t(:eraser)
      find(".grid-editor-cell[data-r='0'][data-c='0']").click

      expect(page).to have_no_css(".grid-editor-area")
      expect(page).to have_css("button.active[aria-pressed='true']", text: editor_t(:eraser))
      expect(page).to have_no_css(".grid-editor-chooser")
    end
  end

  it "leaves the eraser and offers to place a slot when clicking an empty cell", :aggregate_failures do
    within(grid_card) do
      find("button[aria-label='#{editor_t(:add_column)}']").click
      click_on editor_t(:eraser)
      find(".grid-editor-cell[data-r='0'][data-c='1']").click

      expect(page).to have_css(".grid-editor-chooser", text: editor_t(:choose_slot, size: "1 × 1"))
      expect(page).to have_css("button[aria-pressed='false']:not(.active)", text: editor_t(:eraser))
      expect(page).to have_css(".grid-editor-area", text: "SL5")
    end
  end

  describe "creating a slot from a drawn area" do
    def update_modele
      click_on I18n.t("helpers.submit.update", model: Modele.model_name.human(locale: user.locale), locale: user.locale)
    end

    before do
      within(grid_card) do
        find("button[aria-label='#{editor_t(:add_column)}']").click
        find(".grid-editor-cell[data-r='0'][data-c='1']").click
      end
    end

    it "creates the slot, places it and saves both", :aggregate_failures do
      within(grid_card) do
        fill_in editor_t(:new_slot), with: "SL6"
        click_on editor_t(:create_slot)

        expect(page).to have_css(".grid-editor-area", text: "SL6")
        expect(all("li.composant input[type='text']").map(&:value)).to include("SL6")
      end
      update_modele

      expect(page).to have_no_css(".enclosure-grid-mode")
      expect(enclosure.reload.grid_areas).to eq("SL5 SL6")
      expect(enclosure.composants.pluck(:name)).to contain_exactly("SL5", "SL6")
    end

    it "creates the slot with Enter without submitting the form", :aggregate_failures do
      # stillHere disappears if the page changes, submitted is set as soon as the form submits
      page.execute_script(<<~JS)
        window.stillHere = true
        document.querySelector("form").addEventListener("submit", () => { window.submitted = true })
      JS

      within(grid_card) do
        fill_in(editor_t(:new_slot), with: "SL6").send_keys(:enter)

        expect(page).to have_css(".grid-editor-area", text: "SL6")
      end
      expect(page.evaluate_script("[window.stillHere, window.submitted ?? false]")).to eq([true, false])
    end

    it "refuses a name already used", :aggregate_failures do
      within(grid_card) do
        fill_in editor_t(:new_slot), with: "SL5"
        click_on editor_t(:create_slot)

        expect(page).to have_css(".invalid-feedback", text: editor_t(:err_new_slot_taken))
        expect(page).to have_no_css(".grid-editor-area", text: "SL6")
      end
    end
  end

  it "keeps the slots of a new enclosure when saving fails", :aggregate_failures do
    click_on I18n.t("modeles.form.add_enclosure", locale: user.locale)
    new_card = all(".enclosure-fields").last
    new_card.find("label", text: Enclosure.human_attribute_name("display.grid", locale: user.locale)).click

    within(new_card) do
      find(".grid-editor-cell[data-r='0'][data-c='0']").click
      expect(find(".grid-editor-chooser")).to have_no_text(/\b#{editor_t(:or)}\b/)
      fill_in(editor_t(:new_slot), with: "N1").send_keys(:enter)
      click_on I18n.t("modeles.enclosure_fields.add_slot", locale: user.locale)
      all("li.composant input[type='text']").last.fill_in(with: "N2")
    end
    click_on I18n.t("helpers.submit.update", model: Modele.model_name.human(locale: user.locale), locale: user.locale)

    expect(page).to have_css(".alert-danger", text: "N2")
    expect(all(".enclosure-fields").last.all("li.composant input[type='text']").map(&:value)).to eq(%w[N1 N2])
  end

  it "clears the selection with its own button", :aggregate_failures do
    within(grid_card) do
      first(".grid-editor-swatch").click
      expect(page).to have_css(".grid-editor-tool[data-tool='slot']", text: "SL5")

      click_on editor_t(:clear_selection)
      expect(page).to have_css(".grid-editor-tool[data-tool='none']", text: editor_t(:no_tool))
      expect(page).to have_no_button(editor_t(:clear_selection))
    end
  end

  it "saves a grid with an added empty row", :aggregate_failures do
    within(grid_card) do
      click_on editor_t(:add_row)
    end
    open_advanced_mode

    expect(find_field("modele[enclosures_attributes][2][grid_areas]", visible: :all).value).to eq("SL5\n.")

    click_on I18n.t("helpers.submit.update", model: Modele.model_name.human(locale: user.locale), locale: user.locale)

    expect(page).to have_no_css(".enclosure-grid-mode")
    expect(enclosure.reload.grid_areas).to eq("SL5\n.")
  end

  it "reports a text that cannot be shown as a grid, then recovers", :aggregate_failures do
    open_advanced_mode
    textarea = within(grid_card) { find("textarea") }

    textarea.fill_in(with: "SL5 SL5\nSL5")
    expect(page).to have_css(".alert-warning", text: editor_t(:err_columns, counts: "2, 1"))
    expect(page).to have_no_css(".grid-editor-board")

    textarea.fill_in(with: "SL5 .")
    expect(page).to have_no_css(".alert-warning")
    expect(page).to have_css(".grid-editor-area", text: "SL5")
  end
end
