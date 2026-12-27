extends Node

signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal connection_status_changed(text: String, color: Color)

const DEFAULT_PORT := 24567

var peer: ENetMultiplayerPeer = null
var is_host := false

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func generate_code() -> String:
	var chars := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var out := ""
	for i in range(6):
		out += chars[randi() % chars.length()]
	return out

func host_room(port: int = DEFAULT_PORT) -> bool:
	close_connection()
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_server(port, 8)
	if err != OK:
		connection_status_changed.emit("HOST FAILED (%d)" % err, Color(1.0, 0.25, 0.35))
		return false
	multiplayer.multiplayer_peer = enet
	peer = enet
	is_host = true
	connection_status_changed.emit("HOST LIVE • PORT %d" % port, Color(0.22, 0.94, 0.5))
	return true

func join_room(address: String, port: int = DEFAULT_PORT) -> bool:
	close_connection()
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_client(address.strip_edges(), port)
	if err != OK:
		connection_status_changed.emit("JOIN FAILED (%d)" % err, Color(1.0, 0.25, 0.35))
		return false
	multiplayer.multiplayer_peer = enet
	peer = enet
	is_host = false
	connection_status_changed.emit("CONNECTING TO %s..." % address, Color(0.0, 0.9, 1.0))
	return true

func close_connection() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	peer = null
	is_host = false
	connection_status_changed.emit("OFFLINE / SOLO", Color(0.75, 0.82, 0.95))

func _on_peer_connected(id: int) -> void:
	peer_joined.emit(id)

func _on_peer_disconnected(id: int) -> void:
	peer_left.emit(id)

func _on_connected_to_server() -> void:
	connection_status_changed.emit("CONNECTED (CLIENT)", Color(0.22, 0.94, 0.5))

func _on_connection_failed() -> void:
	connection_status_changed.emit("CONNECTION FAILED", Color(1.0, 0.25, 0.35))

func _on_server_disconnected() -> void:
	connection_status_changed.emit("HOST DISCONNECTED", Color(1.0, 0.5, 0.1))
