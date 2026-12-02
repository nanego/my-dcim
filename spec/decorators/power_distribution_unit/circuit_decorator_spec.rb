# frozen_string_literal: true

require "rails_helper"

RSpec.describe PowerDistributionUnit::CircuitDecorator, type: :decorator do
  let(:circuit) { power_distribution_unit_circuits(:one) }
  let(:decorated_circuit) { circuit.decorated }

  describe ".options_for_select" do
    it do
      expect(described_class.options_for_select(power_distribution_units(:one).circuits)).to contain_exactly(
        ["pdu circuit", 1], ["second circuit per pdu", 3],
      )
    end
  end

  describe "#color_value" do
    let(:circuit) { PowerDistributionUnit::Circuit.new(color:) }

    context "with nil color" do
      let(:color) { nil }

      it { expect(decorated_circuit.color_value).to eq(nil) }
    end

    context "with color" do
      let(:color) { described_class::COLORS_VALUES.keys.first }

      it { expect(decorated_circuit.color_value).to eq(described_class::COLORS_VALUES.values.first) }
    end
  end

  describe "#humanized_max_current" do
    let(:circuit) { PowerDistributionUnit::Circuit.new(max_current:) }

    context "with nil max_current" do
      let(:max_current) { nil }

      it { expect(decorated_circuit.humanized_max_current).to eq(nil) }
    end

    context "with max_current" do
      let(:max_current) { 16 }

      it { expect(decorated_circuit.humanized_max_current).to eq("16 A") }
    end
  end
end
