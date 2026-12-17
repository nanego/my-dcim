# frozen_string_literal: true

json.extract! @port, :id, :position, :vlans, :color, :cablename, :card, :created_at, :updated_at

if @port.paired_connection.present?
  json.connection do
    json.extract! @port.paired_connection, :port, :cable
    json.server @port.paired_connection.port.server, :id, :name, :numero
  end
end

json.server do
  json.extract! @port.server, :id, :name, :slug, :numero
  json.modele @port.server.modele, :id, :name
end
