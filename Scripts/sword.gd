extends Node

@onready var animation_player: AnimationPlayer = $AnimationPlayer
var damage: int = 0

func attack():
	animation_player.play("attack")
	await get_tree().create_timer(.3).timeout
	animation_player.play("RESET")
