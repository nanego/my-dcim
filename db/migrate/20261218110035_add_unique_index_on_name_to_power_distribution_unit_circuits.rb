# frozen_string_literal: true

class AddUniqueIndexOnNameToPowerDistributionUnitCircuits < ActiveRecord::Migration[8.1]
  def change
    add_index :power_distribution_unit_circuits, %i[name record_id record_type], unique: true
  end
end
