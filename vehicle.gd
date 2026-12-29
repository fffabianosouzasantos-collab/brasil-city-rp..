extends CharacterBody3D

@export var acceleration := 12.0
@export var max_speed := 22.0
@export var turn_speed := 1.8
var throttle := 0.0
var steering := 0.0
var driven := false

func _ready():
    var chassis := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.0, 0.75, 4.0)
    chassis.mesh = mesh
    chassis.position.y = 0.75
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.78, 0.12, 0.08)
    chassis.material_override = mat
    add_child(chassis)
    var roof := MeshInstance3D.new()
    var roof_mesh := BoxMesh.new()
    roof_mesh.size = Vector3(1.65, 0.65, 1.8)
    roof.mesh = roof_mesh
    roof.position = Vector3(0, 1.38, -0.15)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.12, 0.2, 0.25)
    roof.material_override = glass
    add_child(roof)
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 1.5, 4.0)
    collider.shape = shape
    collider.position.y = 0.75
    add_child(collider)

func _physics_process(delta: float):
    if not driven:
        return
    var forward := -global_transform.basis.z
    velocity.y = 0.0
    velocity.x = move_toward(velocity.x, forward.x * throttle * max_speed, acceleration * delta)
    velocity.z = move_toward(velocity.z, forward.z * throttle * max_speed, acceleration * delta)
    if abs(throttle) > 0.05:
        rotate_y(-steering * turn_speed * delta * sign(throttle))
    move_and_slide()
