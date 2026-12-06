class_name ItemColetavel
extends Area3D

signal item_coletado(chave_item: String, tipo_item: String, quantidade: int)

@export_group("Configurações do Item")
@export var tipo_item: String = "Moeda"
@export var quantidade: int = 1
@export var altura_acima_do_chao: float = 0.65

var chave_item: String = ""
var _spawn_completo: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_criar_animacao_flutuante()
	call_deferred("_ajustar_posicao_ao_terreno")

func inicializar(chave_unica: String, tipo: String, qtd: int = 1) -> void:
	chave_item = chave_unica
	tipo_item = tipo
	quantidade = qtd

func _ajustar_posicao_ao_terreno() -> void:
	if _spawn_completo or not is_inside_tree():
		return
		
	var space_state := get_world_3d().direct_space_state
	
	var origem := Vector3(global_position.x, global_position.y + 200.0, global_position.z)
	var destino := Vector3(global_position.x, -100.0, global_position.z)
	
	var query := PhysicsRayQueryParameters3D.create(origem, destino)
	
	# --- CORREÇÃO 2: Sintaxe correta do Godot 4 (Array de RIDs) ---
	query.exclude = [get_rid()]
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var resultado := space_state.intersect_ray(query)
	
	if resultado:
		global_position.y = resultado.position.y + altura_acima_do_chao
		_spawn_completo = true

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("Jogador") or body.name == "Player":
		item_coletado.emit(chave_item, tipo_item, quantidade)
		queue_free()

func _criar_animacao_flutuante() -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(self, "rotation:y", TAU, 4.0).as_relative()
	
	var tween_y := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween_y.tween_property(self, "position:y", 0.15, 1.2).as_relative()
	tween_y.tween_property(self, "position:y", -0.15, 1.2).as_relative()
