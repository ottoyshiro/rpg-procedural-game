@tool
class_name ChunkManager
extends Node3D
@export var mundo_estatico: Node3D # Arraste o nó "MundoEstatico" para cá no Inspector

@export_group("Configurações do Preview")
@export var tamanho_grade: int = 3 # Grade 3x3 no editor
@export var tamanho_chunk: int = 64
@export var gerador_ruido: NoiseGenerator
@export var alvo_jogador: Node3D
@export var limite_floating_origin: float = 1000.0

@onready var caverna: CaveGenerator = $"../ItensEstaticos/Cave"
@onready var item_spawner: ItemSpawner = $"../ItemSpawner"
@onready var enemy_spawner: EnemySpawner = $"../EnemySpawner"

var chunks_ativos: Dictionary = {}
var chunk_jogador_atual: Vector2i = Vector2i(999999, 999999)
var origem_do_mundo: Vector3 = Vector3.ZERO

# Botão de Preview no Inspector
@export var atualizar_preview: bool = false:
	set(valor):
		if valor and Engine.is_editor_hint():
			_gerar_preview_editor()
			atualizar_preview = false

# Botão de Limpeza no Inspector
@export var limpar_preview: bool = false:
	set(valor):
		if valor and Engine.is_editor_hint():
			_limpar_preview()
			limpar_preview = false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
		
	var pos_x: float = 20.0
	var pos_z: float = 80.0
	
	if gerador_ruido and caverna:
		var altura_superficie: float = gerador_ruido.obter_altura_global(pos_x, pos_z)
		
		# 1. Posição absoluta real no universo para amostragem do ruído
		var pos_caverna := Vector3(pos_x, altura_superficie, pos_z)
		
		# 2. Alinha a posição base do nó com o deslocamento do mundo
		caverna.global_position = -origem_do_mundo
		
		# 3. Gera a caverna na posição absoluta correta
		caverna.gerar_caverna(1337, pos_caverna)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
		
	if not alvo_jogador or not gerador_ruido:
		return
	
	_verificar_floating_origin()
		
	var posicao_verdadeira: Vector3 = alvo_jogador.global_position + origem_do_mundo
	
	var cx: int = int(floor(posicao_verdadeira.x / float(tamanho_chunk)))
	var cz: int = int(floor(posicao_verdadeira.z / float(tamanho_chunk)))
	var chunk_atual := Vector2i(cx, cz)
	
	if chunk_atual != chunk_jogador_atual:
		chunk_jogador_atual = chunk_atual
		_atualizar_grelha(cx, cz)

func _gerar_preview_editor() -> void:
	_limpar_preview()
	
	if not gerador_ruido:
		print("Arraste o NoiseGenerator para a propriedade no Inspector!")
		return
		
	print("Gerando preview do terreno no editor...")
	
	var raio: int = int(tamanho_grade / 2.0)
	for x in range(-raio, raio + 1):
		for z in range(-raio, raio + 1):
			var chunk := Chunk.new()
			chunk.name = "PreviewChunk_%d_%d" % [x, z]
			chunk.tamanho_chunk = tamanho_chunk
			chunk.gerador_ruido = gerador_ruido
			chunk.position = Vector3(x * tamanho_chunk, 0, z * tamanho_chunk)
			
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			chunk.material_override = mat
			
			add_child(chunk)
			chunk.owner = get_tree().edited_scene_root
			chunk.gerar_chunk(x, z)
			
	if caverna:
		var pos_x: float = 1.0
		var pos_z: float = 1.0
		var altura := gerador_ruido.obter_altura_global(pos_x, pos_z)
		caverna.gerar_caverna(1337, Vector3(pos_x, altura, pos_z))

func _limpar_preview() -> void:
	for child in get_children():
		if child.name.begins_with("PreviewChunk_"):
			child.free()

func _atualizar_grelha(cx_centro: int, cz_centro: int) -> void:
	var novas_chaves: Array[Vector2i] = []
	
	for x in range(cx_centro - 1, cx_centro + 2):
		for z in range(cz_centro - 1, cz_centro + 2):
			var chave := Vector2i(x, z)
			novas_chaves.append(chave)
			
			if not chunks_ativos.has(chave):
				_criar_chunk(x, z)
				
	var chaves_para_remover := []
	for chave in chunks_ativos.keys():
		if not chave in novas_chaves:
			chaves_para_remover.append(chave)
			
	for chave in chaves_para_remover:
		var chunk_instancia: Chunk = chunks_ativos[chave]
		chunks_ativos.erase(chave)
		if is_instance_valid(chunk_instancia):
			chunk_instancia.queue_free()

func _criar_chunk(cx: int, cz: int) -> void:
	var coord := Vector2i(cx, cz)
	var novo_chunk := Chunk.new()
	novo_chunk.tamanho_chunk = tamanho_chunk
	novo_chunk.gerador_ruido = gerador_ruido
	
	# CORREÇÃO AQUI: Calcula a posição absoluta e desconta o deslocamento do Floating Origin
	var pos_absoluta := Vector3(cx * tamanho_chunk, 0, cz * tamanho_chunk)
	novo_chunk.position = pos_absoluta - origem_do_mundo
	
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	novo_chunk.material_override = mat
	
	add_child(novo_chunk)
	novo_chunk.gerar_chunk(cx, cz)
	
	chunks_ativos[coord] = novo_chunk
	
	if item_spawner:
		item_spawner.spawnar_itens_no_chunk(coord, gerador_ruido.semente, gerador_ruido, tamanho_chunk, novo_chunk)
	if enemy_spawner:
		enemy_spawner.spawnar_inimigos_no_chunk(coord, gerador_ruido.semente, gerador_ruido, tamanho_chunk, novo_chunk)

func _verificar_floating_origin() -> void:
	var pos_cena := alvo_jogador.global_position
	var distancia_centro := Vector2(pos_cena.x, pos_cena.z).length()
	
	if distancia_centro > limite_floating_origin:
		var deslocamento := Vector3(pos_cena.x, 0, pos_cena.z)
		
		origem_do_mundo += deslocamento
		alvo_jogador.global_position -= deslocamento
		
		# Move os chunks ativos
		for chunk in chunks_ativos.values():
			if is_instance_valid(chunk):
				chunk.global_position -= deslocamento
		
		# Move TODOS os elementos fixos de uma única vez
		if is_instance_valid(mundo_estatico):
			mundo_estatico.global_position -= deslocamento

func limpar_chunks_ativos() -> void:
	for chave in chunks_ativos.keys():
		var chunk_instancia: Chunk = chunks_ativos[chave]
		if is_instance_valid(chunk_instancia):
			chunk_instancia.queue_free()
	chunks_ativos.clear()
	chunk_jogador_atual = Vector2i(999999, 999999)
