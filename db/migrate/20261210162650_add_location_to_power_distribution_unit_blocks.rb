# frozen_string_literal: true

class AddLocationToPowerDistributionUnitBlocks < ActiveRecord::Migration[8.1]
  def change
    change_table :power_distribution_unit_blocks, bulk: false do |t|
      t.string :location, null: false, default: "top"

      t.change_default :location, from: "top", to: nil
    end
  end
end
