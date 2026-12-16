# frozen_string_literal: true

class MigrationPortType < ActiveRecord::Base
  self.table_name = :port_types
end

class AddRj12PortType < ActiveRecord::Migration[8.1]
  def up
    MigrationPortType.reset_column_information
    MigrationPortType.find_or_create_by!(name: "RJ12")
  end

  def down; end
end
