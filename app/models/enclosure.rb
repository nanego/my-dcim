# frozen_string_literal: true

class Enclosure < ApplicationRecord
  has_changelog
  acts_as_list scope: [:modele_id]

  belongs_to :modele
  has_many :composants, dependent: :destroy

  enum :display, { vertical: "vertical", horizontal: "horizontal", grid: "grid" }, validate: true

  scope :with_composants, -> { where.associated(:composants).distinct }

  accepts_nested_attributes_for :composants,
                                allow_destroy: true,
                                reject_if: :all_blank

  validate :grid_areas_match_composants

  def deep_dup
    dup.tap do |enclosure|
      enclosure.composants = composants.map(&:dup)
    end
  end

  private

  def grid_areas_match_composants
    return unless grid?

    # A run of dots is an empty cell in CSS grid-template-areas, not a composant
    text_set = grid_areas.to_s.split.grep_v(/\A\.+\z/).to_set
    # Composants removed in the same form no longer need a place on the grid
    composants_set = composants.reject(&:marked_for_destruction?).filter_map { |c| c.name.presence }.to_set

    add_grid_areas_error(:missing_composants, composants_set - text_set)
    add_grid_areas_error(:unknown_composants, text_set - composants_set)
  end

  def add_grid_areas_error(type, names)
    return if names.empty?

    errors.add(:grid_areas, type, names: names.to_a.join(", "), count: names.size, position: position_label)
  end

  # New enclosures get their position from acts_as_list after validation
  def position_label
    return position if position

    modele.enclosures.target.index(self)&.succ if modele
  end
end
