# frozen_string_literal: true

class MigrationPortType < ActiveRecord::Base
  self.table_name = :port_types
end

class MigrationCardType < ActiveRecord::Base
  self.table_name = :card_types

  belongs_to :port_type, class_name: "MigrationPortType"
end

class AddNewPowerPortTypes < ActiveRecord::Migration[8.1]
  def up
    MigrationPortType.reset_column_information

    MigrationPortType.find_by(name: "ALIM").update!(name: "C14")
    MigrationPortType.find_or_create_by!(name: "C13") do { |pt| pt.is_power = true }
    MigrationPortType.find_or_create_by!(name: "C19") do { |pt| pt.is_power = true }
    MigrationPortType.find_or_create_by!(name: "C20") do { |pt| pt.is_power = true }
    MigrationPortType.find_or_create_by!(name: "C39") do { |pt| pt.is_power = true }

    MigrationCardType.reset_column_information

    MigrationCardType.where(port_type: MigrationPortType.find_by(name: "C14")).map do |cd|
      cd.update(name: "#{cd.port_quantity}#{cd.port_type.name}")
    end
  end

  def down; end
end
