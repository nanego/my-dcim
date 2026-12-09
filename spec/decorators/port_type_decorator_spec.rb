# frozen_string_literal: true

require "rails_helper"

RSpec.describe PortTypeDecorator, type: :decorator do
  let(:port_type) { port_types(:one) }
  let(:decorated_port_type) { port_type.decorated }

  describe ".options_for_select" do
    it do
      expect(described_class.options_for_select)
        .to contain_exactly(["C14", 4], ["FC", 1], ["Five", 5], ["IPMI", 3], ["RJ", 2], ["Six", 6])
    end
  end

  describe "#css_class_name" do
    subject(:css_class_name) { decorated_port_type.css_class_name }

    context "with port type is FC" do
      it { is_expected.to eq("portFC") }
    end

    context "with port type is SC" do
      before { port_type.name = "SC" }

      it { is_expected.to eq("portFC") }
    end

    context "with port type is RJ" do
      before { port_type.name = "RJ" }

      it { is_expected.to eq("portRJ") }
    end

    context "with port type is XRJ" do
      before { port_type.name = "XRJ" }

      it { is_expected.to eq("portRJ") }
    end

    context "with port type is C13" do
      before { port_type.name = "C13" }

      it { is_expected.to eq("portC13") }
    end

    context "with port type is C14" do
      before { port_type.name = "C14" }

      it { is_expected.to eq("portC13") }
    end

    context "with port type is C19" do
      before { port_type.name = "C19" }

      it { is_expected.to eq("portC19") }
    end

    context "with port type is C20" do
      before { port_type.name = "C20" }

      it { is_expected.to eq("portC19") }
    end

    context "with port type is C39" do
      before { port_type.name = "C39" }

      it { is_expected.to eq("portC39") }
    end

    context "with port type is SCSI" do
      before { port_type.name = "SCSI" }

      it { is_expected.to eq("portSCSI") }
    end

    context "with port type is Anything_else" do
      before { port_type.name = "Anything_else" }

      it { is_expected.to eq("portSCSI") }
    end
  end
end
