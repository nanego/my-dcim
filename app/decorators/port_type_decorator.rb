# frozen_string_literal: true

class PortTypeDecorator < ApplicationDecorator
  def self.options_for_select(collection = PortType)
    collection.select(:id, :name).sorted.map { |p| [p.to_s, p.id] }
  end

  def css_class_name
    case name
    when "RJ", "XRJ"
      "portRJ"
    when "RJ12",
      "portRJ12"
    when "FC", "SC"
      "portFC"
    when "C13", "C14"
      "portC13"
    when "C19", "C20"
      "portC19"
    when "C39"
      "portC39"
    else
      "portSCSI"
    end
  end
end
