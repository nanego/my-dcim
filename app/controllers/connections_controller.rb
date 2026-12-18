# frozen_string_literal: true

class ConnectionsController < ApplicationController # rubocop:disable Metrics/ClassLength
  def edit # rubocop:disable Metrics/AbcSize,Metrics/PerceivedComplexity,Metrics/CyclomaticComplexity
    authorize!

    @from_port = if params[:from_port_id].present? && params[:from_port_id].to_i.positive?
                   Port.find_by_id(params[:from_port_id])
                 else
                   # TODO: seems to be dead code
                   attachable = if params["card_id"]
                                  Card.find(params.expect("card_id"))
                                elsif params["socket_id"]
                                  PowerDistributionUnit::Socket.find(params.expect("socket_id"))
                                end

                   Port.create(position: params["position"],
                               attachable:,
                               vlans: params["vlans"],
                               color: params["color"],
                               cablename: params["cablename"])
                 end

    @frame = @from_port.frame
    @room = @frame.room
    @from_server = @from_port.server

    unless @from_server
      @from_pdu = @from_port.power_distribution_unit_socket&.block&.record
      @from_pdu ||= @from_port.power_distribution_unit_card&.record
    end

    @coupled_frames = @frame.bay.frames
    @frames = Frame.order(:name)
    @possible_destination_servers = (@coupled_frames + @frames).flatten.uniq.to_h { |f| [f.name, {}] }
    @all_servers_per_frame = (@coupled_frames + @frames).flatten.uniq.to_h { |f| [f.name, {}] }

    @coupled_frames.each { |frame| @possible_destination_servers[frame.name].merge!(frame.power_distribution_units.to_h { |v| [v.name, v.to_gid] }) }
    @frames.each { |frame| @all_servers_per_frame[frame.name].merge!(frame.power_distribution_units.to_h { |v| [v.name, v.to_gid] }) }

    if !@from_port.is_power? || @from_port.attachable.is_a?(Server)
      @coupled_frames.each { |frame| @possible_destination_servers[frame.name].merge!(frame.servers.to_h { |v| [v.name, v.to_gid] }) }
      @frames.each { |frame| @all_servers_per_frame[frame.name].merge!(frame.servers.to_h { |v| [v.name, v.to_gid] }) }
    end

    # Destination port
    if @from_port.connection.present? && @from_port.connection.cable.present?
      @cable = @from_port.connection.cable
    end

    @to_port = @cable.connections.reject { |conn| conn.port_id.to_i == @from_port.id }.first.try(:port) if @cable.present?

    # Destination server
    @to_server = if @to_port.present?
                   @to_port.server
                 elsif @from_port.is_power?
                   nil # @frame.pdus.first
                 else
                   @frame.servers.where("position IS NOT NULL AND modele_id IS NOT NULL").order(:position).first
                 end

    if (@to_port_attached = @to_port&.attached)
      @to_port_attached.create_missing_ports
      @to_port_attached.reload
    end
  end

  def update
    authorize!

    from_port = Port.find(params[:connection][:from_port_id]) # rubocop:disable Rails/StrongParametersExpect
    to_port_id = params[:connection][:to_port_id]

    if to_port_id.present?
      to_port = Port.find(to_port_id)
      @to_server = to_port.server

      unless @to_server
        @to_pdu = to_port.power_distribution_unit_socket&.block&.record
        @to_pdu ||= to_port.power_distribution_unit_card&.record
      end

      from_port.connect_to_port(to_port,
                                params[:connection][:cablename],
                                params[:connection][:color],
                                params[:connection][:vlans],
                                params[:connection][:special_case],
                                params[:connection][:comments])
    else
      from_port.update(vlans: params[:connection][:vlans])
    end

    @from_server = from_port.server

    unless @from_server
      @from_pdu = from_port.circuit&.record
      @from_pdu ||= from_port.power_distribution_unit_card&.record
    end

    respond_to do |format|
      format.html do
        redirect_to connections_edit_path(from_port_id: from_port.id), notice: t(".flashes.updated")
      end
      format.js
    end
  end

  def update_destination_server
    authorize!

    @attachable = GlobalID::Locator.locate(params[:attachable_id], only: [Server, PowerDistributionUnit])

    if @attachable
      @attachable.create_missing_ports
      @attachable.reload
    end

    if @attachable.is_a?(Server) && params[:with_moved_connection]
      @moved_connections = MovedConnection.per_servers([@attachable])
    end
  end

  def draw
    authorize!

    @server = Server.find_by_id(params[:server_id])
    @connections_through_twin_cards = {}
    @server.cards.each do |card|
      card.ports.each do |port|
        twin_card_ports = []
        if card.twin_card
          twin_card_ports << Port.where(attachable: card.twin_card, position: port.position).first
        end
        if port.paired_connection.present?
          paired_connection_port = port.paired_connection.port
          next unless paired_connection_port.attachable.is_a?(Card)

          twin_card_ports << Port.where(attachable: paired_connection_port.card.twin_card, position: paired_connection_port.position).first
        end
        twin_card_ports.compact.uniq.each do |twin_card_port|
          if twin_card_port.present? && twin_card_port.connection.present?
            twin_card_paired_connection = twin_card_port.paired_connection
            if twin_card_paired_connection.present?
              @connections_through_twin_cards[port.id] = { twin_card_port_id: twin_card_port.id,
                                                           twin_card_paired_port_id: twin_card_paired_connection.port_id,
                                                           cable_color: twin_card_port.cable_color,
                                                           cable_name: twin_card_port.cable_name }
            end
          end
        end
      end
    end

    respond_to do |format|
      format.js
    end
  end
end
