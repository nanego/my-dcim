# frozen_string_literal: true

class AddLocationToPowerDistributionUnitCards < ActiveRecord::Migration[8.1]
  def change
    change_table :power_distribution_unit_cards, bulk: false do |t|
      t.string :location, null: false, default: "middle"

      t.change_default :location, from: "middle", to: nil
    end
  end
end
