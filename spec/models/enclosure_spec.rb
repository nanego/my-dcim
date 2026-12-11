# frozen_string_literal: true

require "rails_helper"

RSpec.describe Enclosure do
  # it_behaves_like "changelogable", new_attributes: { display: "New value" }

  describe "associations" do
    it { is_expected.to belong_to(:modele) }
    it { is_expected.to have_many(:composants).dependent(:destroy) }
  end

  describe "#validate_grid_areas_match_composants" do
    let(:enclosure) { enclosures(:grid) }

    context "when grid matches" do
      before { enclosure.valid? }

      it { expect(enclosure.errors.where(:grid_areas, :missing_composants).count).to eq(0) }
      it { expect(enclosure.errors.where(:grid_areas, :unknown_composants).count).to eq(0) }
    end

    context "when a composant is missing" do
      before do
        enclosure.grid_areas = ""
        enclosure.valid?
      end

      it { expect(enclosure.errors.where(:grid_areas, :missing_composants).count).to eq(1) }
      it { expect(enclosure.errors.where(:grid_areas, :unknown_composants).count).to eq(0) }
    end

    context "when unknown composant" do
      before do
        enclosure.grid_areas = "unknown SL5"
        enclosure.valid?
      end

      it { expect(enclosure.errors.where(:grid_areas, :missing_composants).count).to eq(0) }
      it { expect(enclosure.errors.where(:grid_areas, :unknown_composants).count).to eq(1) }
    end

    context "with empty cells" do
      before do
        enclosure.grid_areas = "SL5 .\n... ."
        enclosure.valid?
      end

      it { expect(enclosure.errors.where(:grid_areas, :missing_composants).count).to eq(0) }
      it { expect(enclosure.errors.where(:grid_areas, :unknown_composants).count).to eq(0) }
    end

    context "when the missing composant is removed in the same form" do
      before do
        enclosure.grid_areas = ""
        enclosure.composants.each(&:mark_for_destruction)
        enclosure.valid?
      end

      it { expect(enclosure.errors.where(:grid_areas, :missing_composants).count).to eq(0) }
    end

    context "with the full message shown on the modele" do
      subject(:messages) { modele.errors.full_messages }

      let(:modele) { enclosure.modele }

      before do
        modele.assign_attributes(enclosures_attributes: [{ id: enclosure.id, grid_areas: "unknown other" }])
        modele.valid?
      end

      def error_t(type, **) = I18n.t("activerecord.errors.models.enclosure.attributes.grid_areas.#{type}", **)

      it { is_expected.to include(error_t(:missing_composants, count: 1, names: "SL5", position: enclosure.position)) }

      it do
        expect(messages).to include(error_t(:unknown_composants, count: 2, names: "unknown, other",
                                                                 position: enclosure.position))
      end
    end

    context "when unknown composant and a composant missing" do
      before do
        enclosure.grid_areas = "unknown"
        enclosure.valid?
      end

      it { expect(enclosure.errors.where(:grid_areas, :missing_composants).count).to eq(1) }
      it { expect(enclosure.errors.where(:grid_areas, :unknown_composants).count).to eq(1) }
    end
  end

  describe "#grid_areas_well_formed" do
    subject(:enclosure) { enclosures(:grid) }

    before do
      enclosure.composants.build(name: "SL6")
      enclosure.grid_areas = grid_areas
      enclosure.valid?
    end

    context "with a well formed grid" do
      let(:grid_areas) { "SL5 SL5 .\nSL5 SL5 SL6" }

      it { expect(enclosure.errors[:grid_areas]).to be_empty }
    end

    context "with rows of different lengths" do
      let(:grid_areas) { "SL5 SL6\nSL5" }

      it { expect(enclosure.errors.where(:grid_areas, :uneven_rows).count).to eq(1) }
      it { expect(enclosure.errors.where(:grid_areas, :not_rectangular).count).to eq(0) }
    end

    context "with an area that is not a rectangle" do
      let(:grid_areas) { "SL5 SL5\nSL5 SL6" }

      it { expect(enclosure.errors.where(:grid_areas, :not_rectangular).first&.options).to include(names: "SL5") }
    end

    context "with a name that is not a CSS identifier" do
      let(:grid_areas) { "SL5 SL6 1G" }

      it { expect(enclosure.errors.where(:grid_areas, :invalid_names).first&.options).to include(names: "1G") }
    end

    context "when not displayed as a grid" do
      let(:grid_areas) { "SL5 SL6\nSL5" }

      before { enclosure.display = "vertical" }

      it { expect(enclosure).to be_valid }
    end
  end

  describe ".with_composants" do
    subject(:with_composants) { modele.enclosures.with_composants }

    let(:modele)    { modeles(:four) }
    let(:enclosure) { described_class.create!(position: 0, modele:) }

    before { enclosure }

    context "without composants in enclosure" do
      it { is_expected.not_to include(enclosure) }
    end

    context "with two composants in enclosure" do
      it do
        expect do
          Composant.create!(position: 0, name: "c1", enclosure:)
          Composant.create!(position: 1, name: "c2", enclosure:)
        end.to change(with_composants, :count).from(0).to(1)
      end
    end

    context "with empty enclosure" do
      before do
        Composant.create!(position: 0, name: "c1", enclosure:)
        Composant.create!(position: 1, name: "c2", enclosure:)
      end

      it do
        expect do
          described_class.create!(position: 0, modele: modeles(:four))
        end.not_to change(with_composants, :count)
      end
    end
  end

  describe "#deep_dup" do
    subject(:enclosure) { enclosures(:one) }

    it { expect(enclosure.deep_dup).not_to eq(enclosure) }
    it { expect(enclosure.deep_dup.position).to eq(enclosure.position) }
    it { expect(enclosure.deep_dup.composants.size).to eq(enclosure.composants.size) }
  end
end
