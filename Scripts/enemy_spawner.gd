class_name EnemySpawner
extends Node

@export var cena_inimigo: PackedScene
@export var chance_spawn_chunk: float = 0.5
@export var max_inimigos_por_chunk: int = 2

func spawnar_inimigos_no_chunk(chunk_coord: Vector2i, semente_mundo: int, gerador_ruido: NoiseGenerator, tamanho_chunk: int, pai_node: Node) -> void:
	if not cena_inimigo:
		return

	var semente_chunk: int = semente_mundo + (chunk_coord.x * 1234567) ^ (chunk_coord.y * 7654321)
	var rng := RandomNumberGenerator.new()
	rng.seed = semente_chunk

	if rng.randf() <= chance_spawn_chunk:
		var qtd: int = rng.randi_range(1, max_inimigos_por_chunk)

		for i in range(qtd):
			var offset_x: float = rng.randf_range(6.0, tamanho_chunk - 6.0)
			var offset_z: float = rng.randf_range(6.0, tamanho_chunk - 6.0)

			# Coordenada absoluta usada APENAS para consultar o ruído
			var pos_x_global: float = (chunk_coord.x * tamanho_chunk) + offset_x
			var pos_z_global: float = (chunk_coord.y * tamanho_chunk) + offset_z

			var altura_estimada: float = gerador_ruido.obter_altura_global(pos_x_global, pos_z_global)
			var chave_unica: String = "enemy_%d_%d_idx_%d" % [chunk_coord.x, chunk_coord.y, i]

			var novo_inimigo: Enemy = cena_inimigo.instantiate()
			pai_node.add_child(novo_inimigo)
			
			# CORREÇÃO: Usa position LOCAL dentro do chunk
			novo_inimigo.position = Vector3(offset_x, altura_estimada + 2.0, offset_z)
			novo_inimigo.inicializar(chave_unica)

			_ajustar_posicao_ao_terreno(novo_inimigo)

func _ajustar_posicao_ao_terreno(inimigo: Enemy) -> void:
	await get_tree().physics_frame

	if not is_instance_valid(inimigo) or not inimigo.is_inside_tree():
		return

	var space_state := inimigo.get_world_3d().direct_space_state
	var origem := Vector3(inimigo.global_position.x, inimigo.global_position.y + 100.0, inimigo.global_position.z)
	var destino := Vector3(inimigo.global_position.x, inimigo.global_position.y - 100.0, inimigo.global_position.z)

	var query := PhysicsRayQueryParameters3D.create(origem, destino)
	query.exclude = [inimigo.get_rid()]
	query.collision_mask = 1

	var resultado := space_state.intersect_ray(query)
	if resultado:
		inimigo.global_position.y = resultado.position.y + 1.0
