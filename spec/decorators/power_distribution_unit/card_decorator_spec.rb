# frozen_string_literal: true

require "rails_helper"

RSpec.describe PowerDistributionUnit::CardDecorator, type: :decorator do
  describe ".card_type_grouped_by_port_type_options_for_select" do
    it do # rubocop:disable RSpec/ExampleLength
      expect(described_class.card_type_grouped_by_port_type_options_for_select)
        .to contain_exactly(
          ["C14", [["Card6", 6]]], ["FC", [["Card3", 3]]],
          ["Five", []],
          ["IPMI", [["Card1", 1], ["6C14", 4], ["Card5", 5]]],
          ["RJ", [["Card2", 2]]],
          ["Six", []],
        )
    end
  end

  describe ".location_options_for_select" do
    it do
      expect(described_class.location_options_for_select)
        .to contain_exactly(["Blocs du bas", "bottom"], ["Blocs du centre", "middle"], ["Blocs du haut", "top"])
    end
  end
end
