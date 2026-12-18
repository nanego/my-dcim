# frozen_string_literal: true

class PowerDistributionUnit
  class Block < ApplicationRecord
    LOCATIONS = %w[top middle bottom].freeze

    has_changelog
    acts_as_list scope: %i[record_type record_id location]

    belongs_to :record, polymorphic: true
    has_many :sockets, -> { order(:position) }, dependent: :destroy, inverse_of: :block

    enum :location, LOCATIONS.index_by(&:itself), suffix: true

    accepts_nested_attributes_for :sockets, allow_destroy: true

    default_scope { order(:position) }

    def to_s
      [
        "#{PowerDistributionUnit::Block.human_attribute_name("location.#{location}")} ##{position}",
        "#{sockets.count} #{PowerDistributionUnit::Socket.model_name.human}(s)",
      ].join(" / ")
    end

    def deep_dup
      copy = dup

      copy.tap do |block|
        block.sockets = sockets.map(&:dup)
      end
    end
  end
end
