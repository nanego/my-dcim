# frozen_string_literal: true

class Enclosure < ApplicationRecord
  has_changelog
  acts_as_list scope: [:modele_id]

  belongs_to :modele
  has_many :composants, dependent: :destroy

  # A run of dots is an empty cell in CSS grid-template-areas, not a composant
  EMPTY_CELL = /\A\.+\z/
  # Area names must be CSS identifiers; the grid editor uses the same rule
  AREA_NAME = /\A-?[A-Za-z_][A-Za-z0-9_-]*\z/

  enum :display, { vertical: "vertical", horizontal: "horizontal", grid: "grid" }, validate: true

  scope :with_composants, -> { where.associated(:composants).distinct }

  accepts_nested_attributes_for :composants,
                                allow_destroy: true,
                                reject_if: :all_blank

  validate :grid_areas_well_formed
  validate :grid_areas_match_composants

  def deep_dup
    dup.tap do |enclosure|
      enclosure.composants = composants.map(&:dup)
    end
  end

  private

  def grid_rows
    grid_areas.to_s.lines.map(&:split).reject(&:empty?)
  end

  # Browsers ignore a grid-template-areas value that breaks these rules, which breaks the drawing
  def grid_areas_well_formed
    return unless grid?

    rows = grid_rows
    counts = rows.map(&:size)
    if counts.uniq.size > 1
      errors.add(:grid_areas, :uneven_rows, counts: counts.join(", "), position: position_label)
      return
    end

    names = rows.flatten.grep_v(EMPTY_CELL).uniq
    add_grid_areas_error(:invalid_names, names.grep_v(AREA_NAME))
    add_grid_areas_error(:not_rectangular, names.reject { |name| rectangular?(rows, name) })
  end

  def rectangular?(rows, name)
    cells = rows.each_with_index.flat_map do |row, r|
      row.each_index.select { |c| row[c] == name }.map { |c| [r, c] }
    end
    rs, cs = cells.transpose
    cells.size == (rs.max - rs.min + 1) * (cs.max - cs.min + 1)
  end

  def grid_areas_match_composants
    return unless grid?

    text_set = grid_rows.flatten.grep_v(EMPTY_CELL).to_set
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
