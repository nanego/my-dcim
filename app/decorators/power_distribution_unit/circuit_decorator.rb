# frozen_string_literal: true

class PowerDistributionUnit
  class CircuitDecorator < ApplicationDecorator
    include ApplicationHelper

    COLORS_VALUES = {
      orange: "#FABF8F",
      green: "#C2D69B",
      blue: "#A5B6CA",

      light_orange: "#FDE9D9",
      light_green: "#EAF1DD",
      light_blue: "#D2DAE4",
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
