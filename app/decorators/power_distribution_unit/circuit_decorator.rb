# frozen_string_literal: true

class PowerDistributionUnit
  class CircuitDecorator < ApplicationDecorator
    include ApplicationHelper

    COLORS_VALUES = {
      orange: "#F68931",
      green: "#9ABB5A",
      blue: "#6B87A8",

      light_orange: "#FABF8F",
      light_green: "#C2D69B",
      light_blue: "#A5B6CA",
    }.freeze

    class << self
      def options_for_select(collection = Circuit.all)
        collection.pluck(:name, :id)
      end
    end

    def color_value
      COLORS_VALUES[color&.to_sym]
    end

    def humanized_max_current
      value_with_unit(max_current, :ampere)
    end
  end
end
