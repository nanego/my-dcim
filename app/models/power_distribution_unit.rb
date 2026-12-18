# frozen_string_literal: true

class PowerDistributionUnit < ApplicationRecord
  extend FriendlyId

  acts_as_list scope: [:frame_id]

  friendly_id :slug_candidates, use: %i[slugged history]

  has_changelog associations: { circuits: "*", sockets: "*", cards: "*", blocks: "*" }

  belongs_to :type, class_name: "PowerDistributionUnitType"
  belongs_to :frame

  has_many :circuits, -> { order(:name) }, as: :record, class_name: "PowerDistributionUnit::Circuit", dependent: :destroy, inverse_of: :record
  has_many :blocks, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :top_blocks, -> { top_location }, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :middle_blocks, -> { middle_location }, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :bottom_blocks, -> { bottom_location }, as: :record, class_name: "PowerDistributionUnit::Block", dependent: :destroy, inverse_of: :record
  has_many :sockets, ->(pdu) { order(position: pdu.orientation.presence || :asc) }, class_name: "PowerDistributionUnit::Socket", through: :blocks
  has_many :cards, as: :record, class_name: "PowerDistributionUnit::Card", inverse_of: :record, dependent: :destroy
  has_many :top_cards, -> { top_location }, as: :record, class_name: "PowerDistributionUnit::Card", dependent: :destroy, inverse_of: :record
  has_many :middle_cards, -> { middle_location }, as: :record, class_name: "PowerDistributionUnit::Card", dependent: :destroy, inverse_of: :record
  has_many :bottom_cards, -> { bottom_location }, as: :record, class_name: "PowerDistributionUnit::Card", dependent: :destroy, inverse_of: :record
  has_many :sockets_ports, class_name: "Port", through: :sockets, source: :port
  has_many :cards_ports, class_name: "Port", through: :cards, source: :ports
  has_many :sockets_cables, class_name: "Cable", through: :sockets_ports, source: :cable
  has_many :cards_cables, class_name: "Cable", through: :cards_ports, source: :cable

  has_one :manufacturer, through: :type
  has_one :bay, through: :frame
  has_one :islet, through: :frame
  has_one :room, through: :frame
  has_one :site, through: :room

  enum :orientation, { asc: 0, desc: 1 }, validate: true
  enum :side, { left: 0, right: 1 }, validate: true

  validates :name, presence: true, uniqueness: true
  validates :serial_number, presence: true, uniqueness: true, format: { without: /\s/ }
  validates :ipmi_url, format: URI::DEFAULT_PARSER.make_regexp(%w[http https]), allow_blank: true

  validate :type_cannot_change_if_connections_present

  accepts_nested_attributes_for :circuits, allow_destroy: true
  accepts_nested_attributes_for :top_blocks, allow_destroy: true
  accepts_nested_attributes_for :middle_blocks, allow_destroy: true
  accepts_nested_attributes_for :bottom_blocks, allow_destroy: true
  accepts_nested_attributes_for :cards, allow_destroy: true

  delegate :to_s, to: :name
  delegate :phases_count, to: :type

  before_create :build_associations_from_type
  before_update :build_associations_from_type, if: :will_save_change_to_type_id?

  scope :ordered, -> { order(position: :asc) }

  def should_generate_new_friendly_id?
    slug.blank? || name_changed?
  end

  def deep_dup
    copy = dup

    copy.tap do |pdu|
      _deep_dup_from(self, to: pdu)
    end
  end

  def create_missing_ports
    sockets.each(&:create_missing_ports)
    cards.each(&:create_missing_ports)
  end

  def circuits_per_phase
    circuits.size / phases_count
  end

  def connections?
    @connections ||= Connection.where(port: sockets_ports).or(Connection.where(port: cards_ports)).any?
  end

  private

  def type_cannot_change_if_connections_present
    return if new_record?
    return unless will_save_change_to_type_id?

    errors.add(:type, :connections_present) if connections?
  end

  def slug_candidates
    [
      :name,
      %i[name id],
    ]
  end

  def build_associations_from_type
    _deep_dup_from(type, to: self)
  end

  def _deep_dup_from(source, to:)
    to.circuits = source.circuits.map(&:dup)

    to.blocks = []
    source.blocks.each do |block|
      to.blocks << block.deep_dup.tap do |new_block|
        new_block.sockets.each do |new_socket|
          new_socket.circuit = to.circuits.find { |c| c.name == new_socket.circuit.name }
        end
      end
    end

    to.cards = source.cards.map(&:dup)
  end
end
