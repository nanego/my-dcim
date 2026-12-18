# frozen_string_literal: true

class PowerDistributionUnitType < ApplicationRecord
  has_changelog associations: { circuits: "*", sockets: "*", cards: "*", blocks: "*" }

  belongs_to :manufacturer, counter_cache: true

  has_many :power_distribution_units, dependent: :restrict_with_error, foreign_key: :type_id, inverse_of: :type
  has_many :circuits, -> { order(:name) }, as: :record, class_name: "PowerDistributionUnit::Circuit", dependent: :destroy, inverse_of: :record
  has_many :blocks, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :top_blocks, -> { top_location }, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :middle_blocks, -> { middle_location }, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :bottom_blocks, -> { bottom_location }, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :sockets, class_name: "PowerDistributionUnit::Socket", through: :blocks
  has_many :cards, as: :record, class_name: "PowerDistributionUnit::Card", dependent: :destroy, inverse_of: :record
  has_many :top_cards, -> { top_location }, as: :record, class_name: "PowerDistributionUnit::Card", dependent: :destroy, inverse_of: :record
  has_many :middle_cards, -> { middle_location }, as: :record, class_name: "PowerDistributionUnit::Card", dependent: :destroy, inverse_of: :record
  has_many :bottom_cards, -> { bottom_location }, as: :record, class_name: "PowerDistributionUnit::Card", dependent: :destroy, inverse_of: :record

  enum :current_type, { three_phase: 0, single_phase: 1 }, validate: true

  scope :sorted, -> { order(Arel.sql("LOWER(name)")) }

  validates :name, presence: true
  validates :documentation_url, format: URI::DEFAULT_PARSER.make_regexp(%w[http https]), allow_blank: true

  accepts_nested_attributes_for :circuits, allow_destroy: true
  accepts_nested_attributes_for :top_blocks, allow_destroy: true
  accepts_nested_attributes_for :middle_blocks, allow_destroy: true
  accepts_nested_attributes_for :bottom_blocks, allow_destroy: true
  accepts_nested_attributes_for :cards, allow_destroy: true

  delegate :to_s, to: :name

  def deep_dup
    copy = dup

    copy.tap do |pdu|
      pdu.circuits = circuits.map(&:dup)

      pdu.blocks = []
      blocks.each do |block|
        pdu.blocks << block.deep_dup.tap do |new_block|
          new_block.sockets.each do |new_socket|
            new_socket.circuit = pdu.circuits.find { |c| c.name == new_socket.circuit.name }
          end
        end
      end

      pdu.cards = cards.map(&:dup)
    end
  end

  def phases_count
    case current_type.to_sym
    when :three_phase then 3
    when :single_phase then 1
    else
      raise "Can't define phases count for current_type '#{current_type}'"
    end
  end

  def circuits_per_phase
    circuits.size / phases_count
  end
end
