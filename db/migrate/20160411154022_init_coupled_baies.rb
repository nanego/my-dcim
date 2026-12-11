# frozen_string_literal: true

class InitCoupledBaies < ActiveRecord::Migration[4.2]
  def up
    previous_baie = nil
    return unless defined?(Baie)

    Baie.order(:salle_id, :ilot, :position).each do |baie|
      if previous_baie.present? &&
         previous_baie.has_no_coupled_frame? &&
         previous_baie.salle == baie.salle &&
         previous_baie.ilot == baie.ilot

        CoupleBaie.create!(baie_one: previous_baie, baie_two: baie)

      end

      previous_baie = baie
    end
  end

  def down
    CoupleBaie.delete_all
  end
end
