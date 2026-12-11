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
