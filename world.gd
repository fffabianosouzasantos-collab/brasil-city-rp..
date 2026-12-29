extends Node3D

var player: CharacterBody3D
var car: CharacterBody3D
var cash := 2500
var job := "Desempregado"
var driving := false
var hud_label: Label
var gps_label: Label
var destination_picker: OptionButton
var vehicle_button: Button
var fuel_button: Button
var traffic_cars: Array[Dictionary] = []
var destination_names := ["Bauru", "Jaú", "Marília", "Botucatu", "Lins", "São Carlos"]
var destination_positions := [
    Vector3(0, 0, -105), Vector3(145, 0, 125), Vector3(-175, 0, 125),
    Vector3(0, 0, 245), Vector3(-185, 0, -115), Vector3(190, 0, -135)
]
var gps_index := 0
var last_car_position := Vector3.ZERO
var fuel := 78.0
var hud_message := ""
var gps_refresh_timer := 0.0
var network_client: Node
var network_label: Label
var network_url_input: LineEdit
var remote_nodes: Dictionary = {}
var follow_camera: Camera3D

func _ready():
    randomize()
    _make_environment()
    _make_ground_and_city()
    _make_regions()
    _make_gas_station(Vector3(25, 0, 34))
    _make_player()
    _make_vehicle()
    _make_camera()
    _make_traffic()
    _make_hud()
    _setup_network()
    last_car_position = car.global_position

func _make_environment():
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -30, 0)
    sun.light_energy = 1.1
    sun.shadow_enabled = false
    add_child(sun)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.42, 0.67, 0.86, 1)
    e.sky = Sky.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.7, 0.78, 0.9)
    e.ambient_light_energy = 0.7
    env.environment = e
    add_child(env)

func _box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color, collision := true) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mesh.material_override = mat
    parent.add_child(mesh)
    if collision:
        var body := StaticBody3D.new()
        body.position = pos
        var shape := CollisionShape3D.new()
        var box_shape := BoxShape3D.new()
        box_shape.size = dimensions
        shape.shape = box_shape
        body.add_child(shape)
        parent.add_child(body)
    return mesh

func _make_ground_and_city():
    _box(self, Vector3(0, -0.35, 0), Vector3(620, 0.5, 620), Color(0.22, 0.48, 0.24), true)
    _box(self, Vector3(0, -0.05, 0), Vector3(180, 0.12, 12), Color(0.12, 0.13, 0.15), false)
    _box(self, Vector3(0, -0.04, 0), Vector3(12, 0.13, 180), Color(0.12, 0.13, 0.15), false)
    var colors := [Color(0.72,0.67,0.56), Color(0.55,0.63,0.7), Color(0.75,0.75,0.72), Color(0.68,0.52,0.4)]
    for x in [-48, -28, 28, 48]:
        for z in [-48, -28, 28, 48]:
            var h := randf_range(9, 24)
            _box(self, Vector3(x, h / 2.0, z), Vector3(12, h, 12), colors[randi() % colors.size()], false)
    for i in range(8):
        var x := -35 + i * 10
        _box(self, Vector3(x, 0.65, 8), Vector3(4.2, 1.3, 2.0), Color(0.08, 0.22 + randf() * 0.5, 0.75 - randf() * 0.3))
    _box(self, Vector3(0, 0.03, 18), Vector3(18, 0.12, 10), Color(0.65, 0.64, 0.58), false)

func _make_regions():
    _make_road_segment(Vector3(0,0,-105), Vector3(145,0,125), 9.0)
    _make_road_segment(Vector3(0,0,-105), Vector3(-175,0,125), 9.0)
    _make_road_segment(Vector3(0,0,-105), Vector3(0,0,245), 9.0)
    _make_road_segment(Vector3(0,0,-105), Vector3(-185,0,-115), 8.0)
    _make_road_segment(Vector3(0,0,-105), Vector3(190,0,-135), 8.0)
    _make_road_segment(Vector3(0,0,0), Vector3(0,0,-105), 10.0)
    _make_region_hub("BAURU", destination_positions[0], Color(0.72,0.62,0.43), 1.0)
    _make_region_hub("JAÚ", destination_positions[1], Color(0.65,0.72,0.58), 0.72)
    _make_region_hub("MARÍLIA", destination_positions[2], Color(0.66,0.67,0.78), 0.82)
    _make_region_hub("BOTUCATU", destination_positions[3], Color(0.72,0.68,0.58), 0.78)
    _make_region_hub("LINS", destination_positions[4], Color(0.68,0.74,0.65), 0.65)
    _make_region_hub("SÃO CARLOS", destination_positions[5], Color(0.62,0.69,0.76), 0.82)
    _make_sign("RODOVIA REGIONAL • INTERIOR DE SP", Vector3(0,0,112))

func _make_road_segment(start: Vector3, finish: Vector3, road_width: float):
    var delta := finish - start
    var length := delta.length()
    var road := MeshInstance3D.new()
    var road_mesh := BoxMesh.new()
    road_mesh.size = Vector3(road_width, 0.16, length)
    road.mesh = road_mesh
    road.position = (start + finish) * 0.5 + Vector3(0, 0.02, 0)
    road.rotation.y = atan2(delta.x, delta.z)
    var asphalt := StandardMaterial3D.new()
    asphalt.albedo_color = Color(0.11, 0.12, 0.13)
    road.material_override = asphalt
    add_child(road)
    var marks := int(length / 12.0)
    for i in range(marks):
        var t := (float(i) + 0.5) / max(1.0, float(marks))
        var mark := MeshInstance3D.new()
        var mark_mesh := BoxMesh.new()
        mark_mesh.size = Vector3(0.22, 0.035, 3.8)
        mark.mesh = mark_mesh
        mark.position = start.lerp(finish, t) + Vector3(0, 0.115, 0)
        mark.rotation.y = atan2(delta.x, delta.z)
        var paint := StandardMaterial3D.new()
        paint.albedo_color = Color(0.92, 0.88, 0.68)
        mark.material_override = paint
        add_child(mark)

func _make_region_hub(region_name: String, center: Vector3, tint: Color, scale_factor: float):
    _box(self, center + Vector3(0,0.02,0), Vector3(42,0.12,34) * scale_factor, Color(0.48,0.48,0.42), false)
    var offsets := [Vector3(-18,0,-13), Vector3(0,0,-15), Vector3(18,0,-12), Vector3(-17,0,12), Vector3(3,0,14), Vector3(19,0,12)]
    for i in range(offsets.size()):
        var h := (8 + (i % 3) * 4) * scale_factor
        var bcolor := tint.lerp(Color(0.86,0.82,0.72), float(i % 2) * 0.25)
        _box(self, center + Vector3(offsets[i].x * scale_factor, h / 2.0, offsets[i].z * scale_factor), Vector3(9,h,9) * scale_factor, bcolor, false)
    _make_sign(region_name, center + Vector3(0,0.1,-27 * scale_factor))

func _make_sign(label_text: String, pos: Vector3):
    _box(self, pos + Vector3(0,1.5,0), Vector3(0.35,3.0,0.35), Color(0.22,0.18,0.13), false)
    var board := _box(self, pos + Vector3(0,3.2,0), Vector3(9.0,1.4,0.35), Color(0.08,0.32,0.18), false)
    var label := Label3D.new()
    label.text = label_text
    label.position = pos + Vector3(0,3.05,0.22)
    label.font_size = 48
    label.modulate = Color.WHITE
    add_child(label)

func _make_gas_station(pos: Vector3):
    # Small roadside service station with canopy, shop and two fuel pumps.
    _box(self, pos + Vector3(0,0.08,0), Vector3(24,0.16,18), Color(0.34,0.34,0.32), false)
    _box(self, pos + Vector3(0,4.2,0), Vector3(18,0.5,12), Color(0.9,0.83,0.12), false)
    for x in [-7.0, 7.0]:
        _box(self, pos + Vector3(x,2.1,-4.5), Vector3(0.45,4.2,0.45), Color(0.8,0.8,0.78), false)
    _box(self, pos + Vector3(-2,1.5,8), Vector3(9,3,6), Color(0.78,0.78,0.72))
    for x in [-4.0, 0.0, 4.0]:
        _box(self, pos + Vector3(x,1.0,-1.0), Vector3(1.0,2.0,1.0), Color(0.82,0.12,0.08), false)
        _box(self, pos + Vector3(x,1.75,-1.0), Vector3(0.7,0.25,0.7), Color(0.12,0.12,0.12), false)
    var sign := Label3D.new()
    sign.text = "POSTO BRASIL • COMBUSTÍVEL"
    sign.position = pos + Vector3(0,5.4,-5.0)
    sign.font_size = 42
    sign.modulate = Color(0.08,0.08,0.08)
    add_child(sign)

func _make_player():
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0,0.2,25)
    player.set_script(load("res://scripts/player.gd"))
    add_child(player)

func _make_vehicle():
    car = CharacterBody3D.new()
    car.name = "Carro do jogador"
    car.position = Vector3(7,0.2,25)
    car.set_script(load("res://scripts/vehicle.gd"))
    add_child(car)

func _make_camera():
    follow_camera = Camera3D.new()
    follow_camera.position = Vector3(0, 6, 11)
    follow_camera.rotation_degrees.x = -18
    follow_camera.current = true
    player.add_child(follow_camera)

func _attach_camera(target: Node3D):
    if follow_camera == null:
        return
    var old_parent := follow_camera.get_parent()
    if old_parent:
        old_parent.remove_child(follow_camera)
    target.add_child(follow_camera)
    follow_camera.position = Vector3(0, 6, 11)
    follow_camera.rotation_degrees = Vector3(-18, 0, 0)
    follow_camera.current = true

func _make_traffic():
    var routes := [
        [Vector3(-78,0.2,0), Vector3(78,0.2,0)],
        [Vector3(0,0.2,-78), Vector3(0,0.2,78)],
        [Vector3(-20,0.2,125), Vector3(125,0.2,125), Vector3(125,0.2,40)]
    ]
    var colors := [Color(0.15,0.35,0.8), Color(0.85,0.8,0.7), Color(0.12,0.12,0.13), Color(0.7,0.12,0.08)]
    for i in range(3):
        var traffic_car := Node3D.new()
        traffic_car.name = "Trânsito NPC %d" % i
        var body := MeshInstance3D.new()
        var body_mesh := BoxMesh.new()
        body_mesh.size = Vector3(2.0,0.8,4.0)
        body.mesh = body_mesh
        var material := StandardMaterial3D.new()
        material.albedo_color = colors[i]
        body.material_override = material
        body.position.y = 0.65
        traffic_car.add_child(body)
        add_child(traffic_car)
        var route: Array = routes[i]
        traffic_car.position = route[0]
        traffic_cars.append({"node": traffic_car, "route": route, "segment": 0, "progress": 0.0, "speed": 10.0 + i * 2.0})

func _make_hud():
    var layer := CanvasLayer.new()
    add_child(layer)
    var viewport_size := get_viewport().get_visible_rect().size
    var panel := PanelContainer.new()
    panel.position = Vector2(14,14)
    panel.custom_minimum_size = Vector2(250,112)
    layer.add_child(panel)
    hud_label = Label.new()
    hud_label.text = "BRASIL CITY RP\nDinheiro: R$ 2.500\nTrabalho: Desempregado\nCombustível: 78%"
    panel.add_child(hud_label)
    gps_label = Label.new()
    gps_label.position = Vector2(14,132)
    gps_label.text = "GPS: Bauru"
    layer.add_child(gps_label)
    destination_picker = OptionButton.new()
    destination_picker.position = Vector2(14,160)
    destination_picker.size = Vector2(190,42)
    for name in destination_names:
        destination_picker.add_item(name)
    destination_picker.select(gps_index)
    destination_picker.item_selected.connect(_on_destination_selected)
    layer.add_child(destination_picker)
    var joystick := Control.new()
    joystick.set_script(load("res://scripts/virtual_joystick.gd"))
    joystick.position = Vector2(18, max(220.0, viewport_size.y - 190.0))
    joystick.size = Vector2(170,170)
    layer.add_child(joystick)
    joystick.direction_changed.connect(_on_mobile_direction)
    vehicle_button = Button.new()
    vehicle_button.text = "ENTRAR NO CARRO"
    vehicle_button.position = Vector2(max(220.0, viewport_size.x - 190.0), max(210.0, viewport_size.y - 170.0))
    vehicle_button.size = Vector2(176,48)
    layer.add_child(vehicle_button)
    vehicle_button.pressed.connect(_toggle_vehicle)
    fuel_button = Button.new()
    fuel_button.text = "ABASTECER"
    fuel_button.position = Vector2(max(220.0, viewport_size.x - 190.0), max(210.0, viewport_size.y - 116.0))
    fuel_button.size = Vector2(176,42)
    layer.add_child(fuel_button)
    fuel_button.pressed.connect(_refuel)
    var job_button := Button.new()
    job_button.text = "ACEITAR EMPREGO"
    job_button.position = Vector2(max(220.0, viewport_size.x - 190.0), max(210.0, viewport_size.y - 68.0))
    job_button.size = Vector2(176,42)
    layer.add_child(job_button)
    job_button.pressed.connect(_accept_job)
    var mission_button := Button.new()
    mission_button.text = "MISSÃO: ENTREGA"
    mission_button.position = Vector2(max(220.0, viewport_size.x - 380.0), max(210.0, viewport_size.y - 68.0))
    mission_button.size = Vector2(176,42)
    layer.add_child(mission_button)
    mission_button.pressed.connect(_complete_mission)
    var help := Label.new()
    help.text = "WASD / analógico: mover | E: entrar/sair | Pare no posto para abastecer"
    help.position = Vector2(270,18)
    layer.add_child(help)
    network_url_input = LineEdit.new()
    network_url_input.placeholder_text = "ws://IP-DO-SERVIDOR:9080 ou wss://..."
    network_url_input.text = "ws://127.0.0.1:9080"
    network_url_input.position = Vector2(270, 52)
    network_url_input.size = Vector2(260, 38)
    layer.add_child(network_url_input)
    var online_button := Button.new()
    online_button.text = "CONECTAR ONLINE"
    online_button.position = Vector2(540, 52)
    online_button.size = Vector2(170, 38)
    online_button.pressed.connect(_connect_online)
    layer.add_child(online_button)
    network_label = Label.new()
    network_label.text = "Offline • modo solo"
    network_label.position = Vector2(270, 94)
    layer.add_child(network_label)

func _setup_network():
    network_client = Node.new()
    network_client.set_script(load("res://scripts/network_client.gd"))
    add_child(network_client)
    network_client.status_changed.connect(_on_network_status)
    network_client.players_changed.connect(_on_network_players_changed)

func _connect_online():
    if network_client != null:
        network_client.connect_to_server(network_url_input.text)

func _on_network_status(message: String):
    if network_label:
        network_label.text = message

func _on_network_players_changed(players: Dictionary):
    var keep: Array[String] = []
    for id in players.keys():
        if str(id) == str(network_client.local_id):
            continue
        keep.append(str(id))
        var data: Dictionary = players[id]
        if not remote_nodes.has(str(id)):
            var avatar := Node3D.new()
            avatar.name = "Jogador remoto " + str(id)
            var mesh := MeshInstance3D.new()
            var capsule := CapsuleMesh.new()
            capsule.radius = 0.42
            capsule.height = 1.8
            mesh.mesh = capsule
            mesh.position.y = 0.9
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color(0.95, 0.72, 0.16)
            mesh.material_override = mat
            avatar.add_child(mesh)
            var tag := Label3D.new()
            tag.text = str(data.get("name", "Jogador"))
            tag.position.y = 2.0
            tag.font_size = 28
            avatar.add_child(tag)
            add_child(avatar)
            remote_nodes[str(id)] = avatar
        var remote: Node3D = remote_nodes[str(id)]
        remote.position = Vector3(float(data.get("x", 0.0)), float(data.get("y", 0.2)), float(data.get("z", 25.0)))
        remote.rotation.y = float(data.get("r", 0.0))
    for old_id in remote_nodes.keys():
        if not keep.has(str(old_id)):
            remote_nodes[old_id].queue_free()
            remote_nodes.erase(old_id)

func _on_mobile_direction(value: Vector2):
    if driving:
        car.throttle = -value.y
        car.steering = value.x
    else:
        player.mobile_direction = value

func _on_destination_selected(index: int):
    gps_index = index
    _update_gps()

func _update_gps():
    var origin := car.global_position if driving else player.global_position
    var distance := origin.distance_to(destination_positions[gps_index])
    gps_label.text = "GPS: %s • %.0f m (escala do jogo)" % [destination_names[gps_index], distance]

func _accept_job():
    job = "Entregador"
    _refresh_hud("Emprego aceito: faça entregas pela região!")

func _complete_mission():
    cash += 350
    _refresh_hud("Missão concluída! +R$ 350")

func _refresh_hud(message := ""):
    hud_label.text = "BRASIL CITY RP\nDinheiro: R$ %s\nTrabalho: %s\nCombustível: %.0f%%\n%s" % [cash, job, fuel, message]

func _refuel():
    var position_to_check := car.global_position if driving else player.global_position
    var station_position := Vector3(25,0,34)
    if position_to_check.distance_to(station_position) > 22.0:
        _refresh_hud("Chegue perto do posto para abastecer.")
        return
    if cash < 150:
        _refresh_hud("Saldo insuficiente para abastecer.")
        return
    cash -= 150
    fuel = 100.0
    _refresh_hud("Tanque cheio! Abastecimento: R$ 150.")

func _process(delta: float):
    _update_traffic(delta)
    if network_client and network_client.connected:
        var network_actor: Node3D = car if driving else player
        network_client.send_state(network_actor.global_position, network_actor.rotation.y, driving)
    gps_refresh_timer += delta
    if driving:
        car.throttle = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
        car.steering = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
        var travelled := car.global_position.distance_to(last_car_position)
        if travelled > 0.0:
            fuel = max(0.0, fuel - travelled * 0.018)
            last_car_position = car.global_position
            _refresh_hud()
        if fuel <= 0.0:
            car.throttle = 0.0
    if gps_refresh_timer >= 0.25:
        gps_refresh_timer = 0.0
        _update_gps()

func _update_traffic(delta: float):
    for traffic in traffic_cars:
        var route: Array = traffic["route"]
        var segment: int = traffic["segment"]
        var start: Vector3 = route[segment]
        var finish: Vector3 = route[(segment + 1) % route.size()]
        var direction := finish - start
        var segment_length := direction.length()
        var progress: float = traffic["progress"] + float(traffic["speed"]) * delta / max(segment_length, 0.01)
        if progress >= 1.0:
            progress = 0.0
            segment = (segment + 1) % route.size()
        var node: Node3D = traffic["node"]
        node.position = start.lerp(finish, progress)
        if direction.length() > 0.01:
            node.look_at(node.position + direction.normalized(), Vector3.UP)
        traffic["segment"] = segment
        traffic["progress"] = progress

func _input(event: InputEvent):
    if event.is_action_pressed("interact"):
        _toggle_vehicle()

func _toggle_vehicle():
    if not driving and player.global_position.distance_to(car.global_position) < 6.0:
        driving = true
        player.controls_enabled = false
        player.visible = false
        car.driven = true
        _attach_camera(car)
        last_car_position = car.global_position
        vehicle_button.text = "SAIR DO CARRO"
        _refresh_hud("Você entrou no veículo.")
    elif driving:
        driving = false
        car.driven = false
        player.global_position = car.global_position + car.global_transform.basis.x * 2.5
        player.controls_enabled = true
        player.visible = true
        _attach_camera(player)
        vehicle_button.text = "ENTRAR NO CARRO"
        _refresh_hud("Você saiu do veículo.")
