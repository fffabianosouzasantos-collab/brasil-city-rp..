extends CharacterBody3D

@export var speed := 6.0
@export var jump_velocity := 4.5
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var mobile_direction := Vector2.ZERO
var controls_enabled := true

func _ready():
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    var body := MeshInstance3D.new()
    body.mesh = capsule
    body.position.y = 0.9
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.12, 0.32, 0.82)
    body.material_override = material
    add_child(body)
    var collider := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.8
    collider.shape = shape
    collider.position.y = 0.9
    add_child(collider)

func _physics_process(delta: float):
    if not controls_enabled:
        velocity = Vector3.ZERO
        return
    if not is_on_floor():
        velocity.y -= gravity * delta
    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    if mobile_direction.length() > 0.1:
        input_dir = mobile_direction
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    if direction.length() > 0.01:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
        look_at(global_position + direction, Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0, speed)
        velocity.z = move_toward(velocity.z, 0, speed)
    if Input.is_action_just_pressed("ui_accept") and is_on_floor():
        velocity.y = jump_velocity
    move_and_slide()
