# frozen_string_literal: true

class MigrationManufacturer < ActiveRecord::Base
  self.table_name = :manufacturers

  has_many :power_distribution_unit_types,
           class_name: "MigrationPowerDistributionUnitType",
           foreign_key: :manufacturer_id
end

class MigrationPowerDistributionUnitType < ActiveRecord::Base
  self.table_name = :power_distribution_unit_types

  belongs_to :manufacturer, class_name: "MigrationManufacturer", counter_cache: :power_distribution_unit_types_count
end

class CreatePduTypeCounterCacheOnManufacturers < ActiveRecord::Migration[8.1]
  def change
    add_column :manufacturers, :power_distribution_unit_types_count, :integer, null: false, default: 0

    up_only do
      say_with_time "Populate PDUTYpe counter" do
        MigrationManufacturer.find_each do |record|
          MigrationManufacturer.reset_counters(record.id, :power_distribution_unit_types)
        end
      end
    end
  end
end
