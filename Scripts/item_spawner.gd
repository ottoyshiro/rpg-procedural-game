class_name ItemSpawner
extends Node

@export var cena_item: PackedScene
@export var inventario: Inventario

func spawnar_itens_no_chunk(chunk_coord: Vector2i, semente_mundo: int, gerador_ruido: NoiseGenerator, tamanho_chunk: int, pai_node: Node) -> void:
	var semente_chunk: int = semente_mundo + (chunk_coord.x * 73856093) ^ (chunk_coord.y * 19349663)
	var rng := RandomNumberGenerator.new()
	rng.seed = semente_chunk
	
	if rng.randf() < 0.4:
		var qtd_itens: int = rng.randi_range(1, 3)
		
		for i in range(qtd_itens):
			var chave_unica: String = "item_%d_%d_idx_%d" % [chunk_coord.x, chunk_coord.y, i]
			
			if inventario and inventario.item_ja_coletado(chave_unica):
				continue
			
			var offset_x: float = rng.randf_range(4.0, tamanho_chunk - 4.0)
			var offset_z: float = rng.randf_range(4.0, tamanho_chunk - 4.0)
			
			# Coordenada absoluta usada APENAS para consultar o ruído
			var pos_x_global: float = (chunk_coord.x * tamanho_chunk) + offset_x
			var pos_z_global: float = (chunk_coord.y * tamanho_chunk) + offset_z
			
			var altura_y: float = gerador_ruido.obter_altura_global(pos_x_global, pos_z_global)
			
			var novo_item: ItemColetavel = cena_item.instantiate()
			pai_node.add_child(novo_item)
			
			# CORREÇÃO: Usa position LOCAL dentro do chunk
			novo_item.position = Vector3(offset_x, altura_y + 0.8, offset_z)
			novo_item.inicializar(chave_unica, "Cristal", 1)
			
			if inventario:
				novo_item.item_coletado.connect(inventario.registrar_item_coletado)
