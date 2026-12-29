extends Node

signal status_changed(message: String)
signal players_changed(players: Dictionary)

@export var server_url := "ws://127.0.0.1:9080"
@export var player_name := "Visitante"
@export var send_interval := 0.10

var socket := WebSocketPeer.new()
var connected := false
var timer := 0.0
var local_id := ""
var remote_players: Dictionary = {}

func connect_to_server(url := "") -> void:
	if not url.is_empty():
		server_url = url.strip_edges()
	var err := socket.connect_to_url(server_url)
	if err != OK:
		status_changed.emit("Falha ao iniciar conexão (%s)." % err)
		return
	status_changed.emit("Conectando ao servidor...")

func _process(delta: float) -> void:
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
			status_changed.emit("Conectado ao multiplayer!")
			_send({"type": "join", "name": player_name})
		while socket.get_available_packet_count() > 0:
			var packet := socket.get_packet().get_string_from_utf8()
			var parsed = JSON.parse_string(packet)
			if parsed is Dictionary:
				_handle_message(parsed)
	elif state == WebSocketPeer.STATE_CLOSED and connected:
		connected = false
		remote_players.clear()
		players_changed.emit(remote_players)
		status_changed.emit("Desconectado do servidor.")

func send_state(position: Vector3, rotation_y: float, driving: bool) -> void:
	if not connected:
		return
	timer += get_process_delta_time()
	if timer < send_interval:
		return
	timer = 0.0
	_send({"type": "state", "x": position.x, "y": position.y, "z": position.z, "r": rotation_y, "driving": driving})

func _send(data: Dictionary) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(data))

func _handle_message(data: Dictionary) -> void:
	match str(data.get("type", "")):
		"welcome":
			local_id = str(data.get("id", ""))
			status_changed.emit("Online • ID %s" % local_id)
		"players":
			var incoming: Dictionary = data.get("players", {})
			remote_players = incoming
			players_changed.emit(remote_players)
		"notice":
			status_changed.emit(str(data.get("message", "Servidor online")))

func disconnect_from_server() -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.close()
	connected = false
