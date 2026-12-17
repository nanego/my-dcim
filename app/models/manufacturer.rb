# frozen_string_literal: true

class Manufacturer < ApplicationRecord
  has_changelog

  has_many :modeles, dependent: :restrict_with_error
  has_many :servers, through: :modeles
  has_many :bays, dependent: :restrict_with_error
  has_many :power_distribution_unit_types, dependent: :restrict_with_error

  scope :sorted, -> { order(Arel.sql("LOWER(name)")) }

  delegate :to_s, to: :name
end
