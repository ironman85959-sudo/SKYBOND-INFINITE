extends Node3D

const AircraftScript = preload("res://scripts/aircraft.gd")
const WorldScript = preload("res://scripts/world.gd")

var aircraft: CharacterBody3D
var hud: CanvasLayer
var speed_label: Label

func _ready() -> void:
    _build_environment()
    _build_aircraft()
    _build_hud()

func _build_environment() -> void:
    var world := Node3D.new()
    world.name = "ProceduralWorld"
    world.set_script(WorldScript)
    add_child(world)

func _build_aircraft() -> void:
    aircraft = CharacterBody3D.new()
    aircraft.name = "PlayerAircraft"
    aircraft.set_script(AircraftScript)
    add_child(aircraft)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := PanelContainer.new()
    panel.position = Vector2(18, 18)
    hud.add_child(panel)
    speed_label = Label.new()
    speed_label.text = "SKYBOND INFINITE  |  SPEED 0"
    panel.add_child(speed_label)

func _process(_delta: float) -> void:
    if is_instance_valid(aircraft) and is_instance_valid(speed_label):
        speed_label.text = "SKYBOND INFINITE  |  SPEED %03d" % int(aircraft.velocity.length())
