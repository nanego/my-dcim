# frozen_string_literal: true

require "rails_helper"

RSpec.describe ServersHelper do
  let(:card) { cards(:two) }

  before { card.ports.destroy_all }

  def labels(html)
    Capybara.string(html).all("a.port").map(&:text)
  end

  describe "#ports_by_card" do
    subject(:html) do
      helper.ports_by_card(port_type: card.card_type.port_type, port_quantity: 2, ports_data: card.ports, card:)
    end

    it "numbers each uncabled port" do
      expect(labels(html)).to eq(%w[01 02])
    end

    it "starts from the first position of the card" do
      card.first_position = 0

      expect([labels(html), Capybara.string(html).all("small").map(&:text)]).to eq([%w[00 01], %w[0 1]])
    end
  end

  describe "#ports_by_card_minimal" do
    before { card.card_type.update!(rows: 1, columns: 1) }

    it "draws ports without label, whether they exist or not" do
      Port.create!(attachable: card, position: 1)

      expect(labels(helper.ports_by_card_minimal(card: card.reload))).to eq(["", ""])
    end
  end
end
