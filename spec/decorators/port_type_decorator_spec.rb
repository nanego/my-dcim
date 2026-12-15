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

    {
      FC: "portFC",
      SC: "portFC",
      RJ: "portRJ",
      XRJ: "portRJ",
      RJ12: "portRJ12",
      C13: "portC13",
      C14: "portC13",
      C19: "portC19",
      C20: "portC19",
      C39: "portC39",
      SCSI: "portSCSI",
      anything_else: "portSCSI",
    }.each do |pt, port_type_class|
      context "with port type is #{pt}" do
        before { port_type.name = pt }

        it { is_expected.to eq(port_type_class) }
      end
    end
  end
end
