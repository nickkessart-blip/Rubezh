extends CanvasLayer

@onready var fps_label: Label = $Panel/VBox/FPS
@onready var pos_label: Label = $Panel/VBox/Position
@onready var player: Node3D = get_parent().get_node("Player")

func _process(_delta: float) -> void:
    fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
    if player:
        var p := player.global_position
        pos_label.text = "X %.1f   Y %.1f   Z %.1f" % [p.x, p.y, p.z]
