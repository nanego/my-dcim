# frozen_string_literal: true

require "rails_helper"

RSpec.describe PowerDistributionUnit do
  subject(:power_distribution_unit) { power_distribution_units(:one) }

  it_behaves_like "changelogable", object: lambda {
    described_class.new(
      bay: bays(:one),
      type: power_distribution_unit_types(:one),
      orientation: :asc,
      side: :left,
      serial_number: "A1",
      comment: "",
      ipmi_url: "",
      power_line: :a,
      name: "PDU A1",
    )
  }, new_attributes: { comment: "new comment" }

  describe "associations" do
    it { is_expected.to belong_to(:type) }
    it { is_expected.to belong_to(:frame) }

    it { is_expected.to have_many(:circuits).dependent(:destroy).inverse_of(:record) }
    it { is_expected.to have_many(:blocks).dependent(:destroy) }
    it { is_expected.to have_many(:top_blocks).dependent(:destroy).inverse_of(:record) }
    it { is_expected.to have_many(:middle_blocks).dependent(:destroy).inverse_of(:record) }
    it { is_expected.to have_many(:bottom_blocks).dependent(:destroy).inverse_of(:record) }
    it { is_expected.to have_many(:sockets).through(:blocks) }
    it { is_expected.to have_many(:cards).dependent(:destroy) }
    it { is_expected.to have_many(:top_cards).dependent(:destroy).inverse_of(:record) }
    it { is_expected.to have_many(:middle_cards).dependent(:destroy).inverse_of(:record) }
    it { is_expected.to have_many(:bottom_cards).dependent(:destroy).inverse_of(:record) }
    it { is_expected.to have_many(:sockets_ports).through(:sockets) }
    it { is_expected.to have_many(:cards_ports).through(:cards) }
    it { is_expected.to have_many(:sockets_cables).through(:sockets_ports) }
    it { is_expected.to have_many(:cards_cables).through(:cards_ports) }

    it { is_expected.to have_one(:manufacturer).through(:type) }
    it { is_expected.to have_one(:bay).through(:frame) }
    it { is_expected.to have_one(:islet).through(:frame) }
    it { is_expected.to have_one(:room).through(:frame) }
    it { is_expected.to have_one(:site).through(:room) }
  end

  describe "validations" do
    it { is_expected.to define_enum_for(:orientation).with_values(%i[asc desc]) }
    it { is_expected.to define_enum_for(:side).with_values(%i[left right]) }

    it { is_expected.to validate_presence_of(:serial_number) }
    it { is_expected.to validate_uniqueness_of(:serial_number) }
    it { is_expected.to allow_value("1234").for(:serial_number) }
    it { is_expected.not_to allow_value("1 234").for(:serial_number) }

    it { is_expected.to allow_value("").for(:ipmi_url) }
    it { is_expected.to allow_value("http://exemple.com/doc/1").for(:ipmi_url) }
    it { is_expected.not_to allow_value("some invalid url").for(:ipmi_url) }
  end

  describe "nested attributes" do
    it { is_expected.to accept_nested_attributes_for(:circuits) }
    it { is_expected.to accept_nested_attributes_for(:top_blocks) }
    it { is_expected.to accept_nested_attributes_for(:middle_blocks) }
    it { is_expected.to accept_nested_attributes_for(:bottom_blocks) }
    it { is_expected.to accept_nested_attributes_for(:cards) }
  end

  describe "#to_s" do
    it { expect(power_distribution_unit.to_s).to eq power_distribution_unit.name }
  end

  describe "#should_generate_new_friendly_id?" do
    pending
  end

  describe "#deep_dup" do
    subject(:power_distribution_unit) { power_distribution_units(:one) }

    it { expect(power_distribution_unit.deep_dup).not_to eq(power_distribution_unit) }
    it { expect(power_distribution_unit.deep_dup.name).to eq(power_distribution_unit.name) }

    it { expect(power_distribution_unit.deep_dup.circuits.size).to eq(power_distribution_unit.circuits.size) }
    it { expect(power_distribution_unit.deep_dup.circuits.ids).not_to include(*power_distribution_unit.circuits.ids) }

    it { expect(power_distribution_unit.deep_dup.blocks.size).to eq(power_distribution_unit.blocks.size) }
    it { expect(power_distribution_unit.deep_dup.blocks.ids).not_to include(*power_distribution_unit.blocks.ids) }

    it { expect(power_distribution_unit.deep_dup.cards.size).to eq(power_distribution_unit.cards.size) }
    it { expect(power_distribution_unit.deep_dup.cards.ids).not_to include(*power_distribution_unit.cards.ids) }

    it do
      expect(power_distribution_unit.deep_dup.blocks.map(&:sockets).flatten.size)
        .to eq(power_distribution_unit.sockets.size)
    end

    it do
      expect(power_distribution_unit.deep_dup.blocks.map { |b| b.sockets.ids }.flatten)
        .not_to include(*power_distribution_unit.blocks.map { |b| b.sockets.ids }.flatten)
    end

    it do
      expect(power_distribution_unit.deep_dup.blocks.map { |b| b.sockets.pluck(:circuit_id) }.flatten)
        .not_to include(*power_distribution_unit.circuits.ids)
    end

    it do
      expect { power_distribution_unit.deep_dup.update!(name: "New name", serial_number: "AZ1234") }
        .to change(PowerDistributionUnit::Circuit, :count).by(1)
        .and change(PowerDistributionUnit::Block, :count).by(1)
        .and change(PowerDistributionUnit::Socket, :count).by(2)
        .and change(PowerDistributionUnit::Card, :count).by(1)
    end
  end

  describe "#create_missing_ports" do
    it do
      expect do
        power_distribution_unit.create_missing_ports
      end.to change(Port, :count).by(5)
    end
  end

  describe "#circuits_per_phase" do
    subject(:power_distribution_unit) { described_class.new(type:) }

    let(:type) { PowerDistributionUnitType.new(current_type:) }

    context "with single phase" do
      let(:current_type) { "single_phase" }

      before do
        3.times { |i| power_distribution_unit.circuits.build(name: i) }
      end

      it { expect(power_distribution_unit.circuits_per_phase).to eq(3) }
    end

    context "with three phase" do
      let(:current_type) { "three_phase" }

      before do
        6.times { |i| power_distribution_unit.circuits.build(name: i) }
      end

      it { expect(power_distribution_unit.circuits_per_phase).to eq(2) }
    end
  end

  describe "connections?" do
    subject(:connections?) { power_distribution_unit.connections? }

    let(:power_distribution_unit) { power_distribution_units(:two) }

    context "when no connection exists" do
      it { expect(connections?).to be(false) }
    end

    context "when connection exists on socket" do
      before { power_distribution_unit_blocks(:one).update!(record: power_distribution_unit) }

      it { expect(connections?).to be(true) }
    end

    context "when connection exists on cards" do
      before { power_distribution_unit_cards(:one).update!(record: power_distribution_unit) }

      it { expect(connections?).to be(true) }
    end
  end

  describe "#type_cannot_change_if_connections_present" do
    subject(:errors) { power_distribution_unit.errors }

    before do
      power_distribution_unit.type = power_distribution_unit_types(:two)
      power_distribution_unit.valid?
    end

    context "when connections exists" do
      let(:power_distribution_unit) { power_distribution_units(:one) }

      it { expect(errors.where(:type, :connections_present).count).to eq(1) }
    end

    context "when connections deosn't exists" do
      let(:power_distribution_unit) { power_distribution_units(:two) }

      it { expect(errors.where(:type, :connections_present).count).to eq(0) }
    end
  end

  describe "#build_associations_from_type" do
    let(:power_distribution_unit) do
      described_class.create!(
        **power_distribution_units(:one).attributes,
        id: nil,
        type: from_type,
        serial_number: "test123456789",
        name: "test 123456789",
        power_line: :b,
      )
    end

    context "when creating" do
      let(:from_type) { power_distribution_unit_types(:one) }

      it { expect(power_distribution_unit.circuits.size).to eq(from_type.circuits.size) }
      it { expect(power_distribution_unit.circuits.first.name).to eq(from_type.circuits.first.name) }
      it { expect(power_distribution_unit.circuits.ids).not_to include(*from_type.circuits.ids) }

      it { expect(power_distribution_unit.blocks.size).to eq(from_type.blocks.size) }
      it { expect(power_distribution_unit.blocks.first.position).to eq(from_type.blocks.first.position) }
      it { expect(power_distribution_unit.blocks.ids).not_to include(*from_type.blocks.ids) }

      it { expect(power_distribution_unit.cards.size).to eq(from_type.cards.size) }
      it { expect(power_distribution_unit.cards.first.name).to eq(from_type.cards.first.name) }
      it { expect(power_distribution_unit.cards.ids).not_to include(*from_type.cards.ids) }

      it do
        expect(power_distribution_unit.blocks.map(&:sockets).flatten.size)
          .to eq(from_type.sockets.size)
      end

      it do
        expect(power_distribution_unit.blocks.map { |b| b.sockets.ids }.flatten)
          .not_to include(*from_type.blocks.map { |b| b.sockets.ids }.flatten)
      end

      it do
        expect(power_distribution_unit.blocks.map { |b| b.sockets.pluck(:circuit_id) }.flatten)
          .not_to include(*from_type.circuits.ids)
      end

      it do
        expect { power_distribution_unit }
          .to change(PowerDistributionUnit::Circuit, :count).by(1)
          .and change(PowerDistributionUnit::Block, :count).by(1)
          .and change(PowerDistributionUnit::Socket, :count).by(2)
          .and change(PowerDistributionUnit::Card, :count).by(1)
      end
    end

    context "when updating" do
      let(:from_type) { power_distribution_unit_types(:two) }
      let(:to_type) { power_distribution_unit_types(:one) }

      before { power_distribution_unit.update!(type: to_type) }

      it { expect(power_distribution_unit.circuits.size).to eq(to_type.circuits.size) }
      it { expect(power_distribution_unit.circuits.first.name).to eq(to_type.circuits.first.name) }

      it { expect(power_distribution_unit.sockets.size).to eq(to_type.sockets.size) }
      it { expect(power_distribution_unit.sockets.first.name).to eq(to_type.sockets.first.name) }

      it { expect(power_distribution_unit.cards.size).to eq(to_type.cards.size) }
      it { expect(power_distribution_unit.cards.first.name).to eq(to_type.cards.first.name) }
    end
  end
end
