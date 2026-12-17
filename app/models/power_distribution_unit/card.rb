# frozen_string_literal: true

class PowerDistributionUnit
  class Card < CardAbstract
    LOCATIONS = %w[top middle bottom].freeze

    belongs_to :record, polymorphic: true

    enum :location, LOCATIONS.index_by(&:itself), suffix: true

    default_scope { order(created_at: :asc) }

    def to_s
      "#{model_name.human} #{record} / #{card_type}"
    end
  end
end
