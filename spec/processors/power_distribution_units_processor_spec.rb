# frozen_string_literal: true

require "rails_helper"

RSpec.describe PowerDistributionUnitsProcessor do
  subject(:result) { described_class.call(input, params) }

  let(:pdu_attr) do
    { type_id: 1, frame_id: 3, orientation: :asc, side: :left, comment: "", ipmi_url: "", power_line: :a }
  end
  let(:input) { PowerDistributionUnit.all }
  let(:params) { {} }

  describe "when searching" do
    let(:params) { { q: "PDU BA-12" } }

    before do
      PowerDistributionUnit.create!(name: "PDU BA-12 A", serial_number: "101", **pdu_attr, frame_id: 5)
      PowerDistributionUnit.create!(name: "PDU BA-12 B", serial_number: "102", **pdu_attr, frame_id: 5, power_line: :b)
      PowerDistributionUnit.create!(name: "PDU BA-13", serial_number: "103", **pdu_attr)
    end

    it { expect(result.size).to eq(2) }
  end

  describe "when filtering by room_ids" do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:room) { Room.create!(name: "R1", site: sites(:one)) }
    let(:islet) { Islet.create!(name: "I1", room:) }
    let(:bay) { Bay.create!(name: "B1", islet:, bay_type: bay_types(:one)) }
    let(:frame) { Frame.create!(name: "F1", bay:) }
    let(:power_distribution_unit) do
      PowerDistributionUnit.create!(name: "PDU 10", serial_number: "10", **pdu_attr, frame:)
    end

    before do
      power_distribution_unit
      PowerDistributionUnit.create!(
        name: "PDU 11", serial_number: "11", **pdu_attr, frame: frames(:one), power_line: :b,
      )
    end

    context "with one room_ids" do # rubocop:disable RSpec/MultipleMemoizedHelpers
      let(:params) { { room_ids: room.id } }

      it { expect(result.size).to eq(1) }
      it { is_expected.to contain_exactly(power_distribution_unit) }
    end

    context "with many room_ids" do # rubocop:disable RSpec/MultipleMemoizedHelpers
      let(:room_second) { Room.create!(name: "R2", site: sites(:one)) }
      let(:islet_second) { Islet.create!(name: "I2", room: room_second) }
      let(:bay_second) { Bay.create!(name: "B2", islet: islet_second, bay_type: bay_types(:one)) }
      let(:frame_second) { Frame.create!(name: "F2", bay: bay_second) }
      let(:power_distribution_unit_second) do
        PowerDistributionUnit.create!(name: "PDU 12", serial_number: "12", **pdu_attr, frame: frame_second)
      end

      let(:params) { { room_ids: [room.id, room_second.id] } }

      before do
        power_distribution_unit_second
      end

      it { expect(result.size).to eq(2) }
      it { is_expected.to contain_exactly(power_distribution_unit, power_distribution_unit_second) }
    end
  end

  describe "when filtering by islet_ids" do
    let(:islet) { Islet.create!(name: "I1", room: rooms(:one)) }
    let(:bay) { Bay.create!(name: "B1", islet:, bay_type: bay_types(:one)) }
    let(:frame) { Frame.create!(name: "F1", bay:) }
    let(:power_distribution_unit) do
      PowerDistributionUnit.create!(name: "PDU 10", serial_number: "10", **pdu_attr, frame:)
    end

    before do
      power_distribution_unit
      PowerDistributionUnit.create!(
        name: "PDU 11", serial_number: "11", **pdu_attr, frame: frames(:one), power_line: :b,
      )
    end

    context "with one islet_ids" do
      let(:params) { { islet_ids: islet.id } }

      it { expect(result.size).to eq(1) }
      it { is_expected.to contain_exactly(power_distribution_unit) }
    end

    context "with many islet_ids" do # rubocop:disable RSpec/MultipleMemoizedHelpers
      let(:islet_second) { Islet.create!(name: "I2", room: rooms(:one)) }
      let(:bay_second) { Bay.create!(name: "B2", islet: islet_second, bay_type: bay_types(:one)) }
      let(:frame_second) { Frame.create!(name: "F2", bay: bay_second) }
      let(:power_distribution_unit_second) do
        PowerDistributionUnit.create!(name: "PDU 12", serial_number: "12", **pdu_attr, frame: frame_second)
      end

      let(:params) { { islet_ids: [islet.id, islet_second.id] } }

      before do
        power_distribution_unit_second
      end

      it { expect(result.size).to eq(2) }
      it { is_expected.to contain_exactly(power_distribution_unit, power_distribution_unit_second) }
    end
  end

  describe "when filtering by bay_ids" do
    let(:bay) { Bay.create!(name: "B1", islet: islets(:one), bay_type: bay_types(:one)) }
    let(:frame) { Frame.create!(name: "F1", bay:) }
    let(:power_distribution_unit) do
      PowerDistributionUnit.create!(name: "PDU 10", serial_number: "10", **pdu_attr, frame:)
    end

    before do
      power_distribution_unit
      PowerDistributionUnit.create!(
        name: "PDU 11", serial_number: "11", **pdu_attr, frame: frames(:one), power_line: :b,
      )
    end

    context "with one bay_ids" do
      let(:params) { { bay_ids: bay.id } }

      it { expect(result.size).to eq(1) }
      it { is_expected.to contain_exactly(power_distribution_unit) }
    end

    context "with many bay_ids" do # rubocop:disable RSpec/MultipleMemoizedHelpers
      let(:bay_second) { Bay.create!(name: "B2", islet: islets(:one), bay_type: bay_types(:one)) }
      let(:frame_second) { Frame.create!(name: "F2", bay: bay_second) }
      let(:power_distribution_unit_second) do
        PowerDistributionUnit.create!(name: "PDU 12", serial_number: "12", **pdu_attr, frame: frame_second)
      end

      let(:params) { { bay_ids: [bay.id, bay_second.id] } }

      before do
        power_distribution_unit_second
      end

      it { expect(result.size).to eq(2) }
      it { is_expected.to contain_exactly(power_distribution_unit, power_distribution_unit_second) }
    end
  end

  describe "when filtering by frame_ids" do
    let(:frame) { Frame.create!(name: "F1", bay: bays(:one)) }
    let(:power_distribution_unit) do
      PowerDistributionUnit.create!(name: "PDU 10", serial_number: "10", **pdu_attr, frame:)
    end

    before do
      power_distribution_unit
      PowerDistributionUnit.create!(
        name: "PDU 11", serial_number: "11", **pdu_attr, frame: frames(:one), power_line: :b,
      )
    end

    context "with one frame_ids" do
      let(:params) { { frame_ids: frame.id } }

      it { expect(result.size).to eq(1) }
      it { is_expected.to contain_exactly(power_distribution_unit) }
    end

    context "with many frame_ids" do
      let(:frame_second) { Frame.create!(name: "F2", bay: bays(:one)) }
      let(:power_distribution_unit_second) do
        PowerDistributionUnit.create!(name: "PDU 12", serial_number: "12", **pdu_attr, frame: frame_second)
      end

      let(:params) { { frame_ids: [frame.id, frame_second.id] } }

      before do
        power_distribution_unit_second
      end

      it { expect(result.size).to eq(2) }
      it { is_expected.to contain_exactly(power_distribution_unit, power_distribution_unit_second) }
    end
  end

  describe "when filtering by type_ids" do
    let(:type) do
      PowerDistributionUnitType.create!(name: "T1", current_type: :three_phase, manufacturer: manufacturers(:fortinet))
    end
    let(:power_distribution_unit) do
      PowerDistributionUnit.create!(name: "PDU 10", serial_number: "10", **pdu_attr, type:)
    end

    before do
      power_distribution_unit
      PowerDistributionUnit.create!(
        name: "PDU 11",
        serial_number: "11",
        **pdu_attr,
        type: power_distribution_unit_types(:one),
        frame: frames(:one),
        power_line: :b,
      )
    end

    context "with one type_ids" do
      let(:params) { { type_ids: type.id } }

      it { expect(result.size).to eq(1) }
      it { is_expected.to contain_exactly(power_distribution_unit) }
    end

    context "with many type_ids" do
      let(:type_second) do
        PowerDistributionUnitType.create!(
          name: "T2", current_type: :three_phase, manufacturer: manufacturers(:fortinet),
        )
      end
      let(:power_distribution_unit_second) do
        PowerDistributionUnit.create!(
          name: "PDU 12", serial_number: "12", **pdu_attr, type: type_second, power_line: :b,
        )
      end

      let(:params) { { type_ids: [type.id, type_second.id] } }

      before do
        power_distribution_unit_second
      end

      it { expect(result.size).to eq(2) }
      it { is_expected.to contain_exactly(power_distribution_unit, power_distribution_unit_second) }
    end
  end

  describe "when filtering by manufacturer_ids" do
    let(:manufacturer) { Manufacturer.create!(name: "M1") }
    let(:type) { PowerDistributionUnitType.create!(name: "T1", current_type: :three_phase, manufacturer:) }
    let(:power_distribution_unit) do
      PowerDistributionUnit.create!(name: "PDU 10", serial_number: "10", **pdu_attr, type:)
    end

    before do
      power_distribution_unit
      PowerDistributionUnit.create!(
        name: "PDU 11",
        serial_number: "11",
        **pdu_attr,
        type: power_distribution_unit_types(:one),
        frame: frames(:one),
        power_line: :b,
      )
    end

    context "with one manufacturer_ids" do
      let(:params) { { manufacturer_ids: manufacturer.id } }

      it { expect(result.size).to eq(1) }
      it { is_expected.to contain_exactly(power_distribution_unit) }
    end

    context "with many manufacturer_ids" do # rubocop:disable RSpec/MultipleMemoizedHelpers
      let(:manufacturer_second) { Manufacturer.create!(name: "M1") }
      let(:type_second) do
        PowerDistributionUnitType.create!(name: "T1", current_type: :three_phase, manufacturer: manufacturer_second)
      end
      let(:power_distribution_unit_second) do
        PowerDistributionUnit.create!(
          name: "PDU 12", serial_number: "12", **pdu_attr, type: type_second, power_line: :b,
        )
      end

      let(:params) { { manufacturer_ids: [manufacturer.id, manufacturer_second.id] } }

      before do
        power_distribution_unit_second
      end

      it { expect(result.size).to eq(2) }
      it { is_expected.to contain_exactly(power_distribution_unit, power_distribution_unit_second) }
    end
  end

  describe "When searching on every fields" do # rubocop:disable RSpec/MultipleMemoizedHelpers
    let(:room)     { Room.create(name: "R1", site: sites(:one)) }
    let(:islet)    { Islet.create!(name: "I1", room:) }
    let(:bay)      { Bay.create!(name: "A1", islet:, bay_type: bay_types(:one)) }
    let(:frame)    { Frame.create!(name: "F1", bay:) }
    let(:manufacturer) { Manufacturer.create! }
    let(:type) { PowerDistributionUnitType.create!(name: "T1", current_type: :three_phase, manufacturer:) }

    let(:power_distribution_unit) do
      PowerDistributionUnit.create!(name: "PDU BA-101 A", serial_number: 1, **pdu_attr, type:, frame:)
    end

    let(:params) do
      {
        q: "BA-101 A", room_ids: room.id, islet_ids: islet.id, bay_ids: bay.id,
        frame_ids: frame.id, type_ids: type.id, manufacturer_ids: manufacturer.id,
      }
    end

    before { power_distribution_unit }

    it { expect(result.size).to eq(1) }
    it { is_expected.to contain_exactly(power_distribution_unit) }

    described_class::SORTABLE_FIELDS.each do |field|
      context "and sort on #{field}" do # rubocop:disable RSpec/ContextWording, RSpec/MultipleMemoizedHelpers
        let(:params) do
          {
            q: "BA-101 A", room_ids: room.id, islet_ids: islet.id, bay_ids: bay.id,
            frame_ids: frame.id, manufacturer_ids: manufacturer.id, type_ids: type.id,
            sort_by: field,
          }
        end

        it { expect(result.size).to eq(1) }
        it { is_expected.to contain_exactly(power_distribution_unit) }
      end
    end
  end

  describe "when sorting" do
    pending "TODO"
  end
end
