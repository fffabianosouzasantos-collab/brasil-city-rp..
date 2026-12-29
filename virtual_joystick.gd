extends Control

signal direction_changed(value: Vector2)
var active := false
var pointer := -1
var center := Vector2.ZERO
var radius := 75.0

func _ready():
    custom_minimum_size = Vector2(180, 180)
    mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event):
    if event is InputEventScreenTouch:
        if event.pressed and not active:
            active = true
            pointer = event.index
            center = event.position
            direction_changed.emit(Vector2.ZERO)
        elif not event.pressed and event.index == pointer:
            active = false
            pointer = -1
            direction_changed.emit(Vector2.ZERO)
    elif event is InputEventScreenDrag and active and event.index == pointer:
        var v = (event.position - center) / radius
        direction_changed.emit(Vector2(clamp(v.x,-1,1), clamp(v.y,-1,1)))

func _draw():
    draw_circle(size/2, 78, Color(0.05,0.08,0.12,0.35))
    draw_circle(size/2, 30, Color(0.8,0.85,0.95,0.45))
