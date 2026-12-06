class_name MinimapCamera
extends Camera3D

@export var alvo_jogador: Node3D
@export var altura_camera: float = 150.0

func _process(_delta: float) -> void:
	if alvo_jogador:
		# Copia apenas as posições X e Z do jogador
		global_position = Vector3(
			alvo_jogador.global_position.x,
			altura_camera,
			alvo_jogador.global_position.z
		)
