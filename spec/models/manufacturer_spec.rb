# frozen_string_literal: true

require "rails_helper"

RSpec.describe Manufacturer do
  subject(:manufacturer) { described_class.new(name: "BULL") }

  it_behaves_like "changelogable", new_attributes: { name: "New name" }

  describe "associations" do
    it { is_expected.to have_many(:modeles) }
    it { is_expected.to have_many(:bays) }
    it { is_expected.to have_many(:servers).through(:modeles) }
    it { is_expected.to have_many(:power_distribution_unit_types) }
  end

  describe "#to_s" do
    it { expect(manufacturer.to_s).to eq manufacturer.name }
  end
end
