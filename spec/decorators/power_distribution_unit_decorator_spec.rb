# frozen_string_literal: true

require "rails_helper"

RSpec.describe PowerDistributionUnitDecorator, type: :decorator do
  let(:user) { users(:admin) }
  let(:pdu) { power_distribution_units(:one) }
  let(:decorated_pdu) { pdu.decorated }

  describe ".options_for_select" do
    it do
      expect(described_class.options_for_select)
        .to contain_exactly(["PDU frame 1", 1], ["PDU frame 4", 2])
    end
  end

  describe ".rooms_options_for_select" do
    it do
      expect(described_class.rooms_options_for_select(user))
        .to contain_exactly(
          ["Site 1 - S1", 1], ["Site 1 - S2", 2], ["Site 1 - S5", 5], ["Site 2 - S3", 3], ["Site 2 - S4", 4],
          ["Site 3 - S6", 6],
        )
    end
  end

  describe ".islets_options_for_select" do
    it do
      expect(described_class.islets_options_for_select(user))
        .to contain_exactly(
          ["Ilot Islet1 S1", 1], ["Ilot Islet2 S1", 2], ["Ilot Islet3 S1", 3], ["Ilot Islet4 S6", 4],
          ["Ilot Islet5 S1", 5],
        )
    end
  end

  describe ".bays_options_for_select" do
    it do
      expect(described_class.bays_options_for_select(user))
        .to contain_exactly(
          ["Baie vide", 3], ["Baie vide", 5], ["MyFrame1 / MyFrame2", 1], ["MyFrame3 / MyFrame4", 2],
          ["MyFrame5", 4],
        )
    end
  end

  describe ".frames_options_for_select" do
    it do
      expect(described_class.frames_options_for_select(user))
        .to contain_exactly(
          ["MyFrame1", 1], ["MyFrame2", 2], ["MyFrame3", 3], ["MyFrame4", 4], ["MyFrame5", 5],
        )
    end
  end

  describe ".power_distribution_unit_types_options_for_select" do
    it do
      expect(described_class.power_distribution_unit_types_options_for_select)
        .to contain_exactly(["PDU type name 1", 1], ["PDU type name 2", 2], ["PDU type name 3", 3])
    end
  end

  describe ".manufacturers_options_for_select" do
    it do
      expect(described_class.manufacturers_options_for_select)
        .to contain_exactly(["Fourth", 4], ["Third", 3], ["fortinet", 1], ["juniper", 2])
    end
  end

  describe ".side_options_for_select" do
    it do
      expect(described_class.side_options_for_select)
        .to contain_exactly(%w[Droite right], %w[Gauche left])
    end
  end

  describe ".orientation_options_for_select" do
    it do
      expect(described_class.orientation_options_for_select)
        .to contain_exactly(%w[Ascendant asc], %w[Descendant desc])
    end
  end

  describe "#power_line_badge_component" do
    subject(:component) { decorated_pdu.power_line_badge_component }

    context "with A power line" do
      it { is_expected.to be_a(BadgeComponent) }
      it { expect(component.instance_variable_get(:@text)).to eq("A") }
      it { expect(component.instance_variable_get(:@variant)).to eq(:default) }
      it { expect(component.instance_variable_get(:@color)).to eq(:light) }
    end

    context "with B power line" do
      let(:pdu) { power_distribution_units(:two) }

      it { is_expected.to be_a(BadgeComponent) }
      it { expect(component.instance_variable_get(:@text)).to eq("B") }
      it { expect(component.instance_variable_get(:@variant)).to eq(:default) }
      it { expect(component.instance_variable_get(:@color)).to eq(:light) }
    end
  end

  describe "#full_location" do
    it { expect(decorated_pdu.full_location).to eq("Site 1 - Ilot Islet1 S1") }
  end

  describe "#in_frame_location" do
    it { expect(decorated_pdu.in_frame_location).to eq("MyFrame1 - G") }
  end

  describe "#color_value" do
    let(:pdu) { PowerDistributionUnit.new(color:) }

    context "with nil color" do
      let(:color) { nil }

      it { expect(decorated_pdu.color_value).to eq(nil) }
    end

    context "with color" do
      let(:color) { described_class::COLORS_VALUES.keys.first }

      it { expect(decorated_pdu.color_value).to eq(described_class::COLORS_VALUES.values.first) }
    end
  end
end
