extends Node

signal inimigo_morto(chave_inimigo: String)# Adicione no topo do NewAutoloadScript.gd
signal jogo_iniciado
signal jogador_morreu
signal vitoria_alcancada

var jogo_encerrado: bool = false

const CAMINHO_SAVE: String = "user://savegame.json"

var salvo_nesta_sessao: bool = false
var carregar_apos_reinicio: bool = false

# Flag para saber se devemos carregar o save ao abrir a cena do jogo
var deve_carregar_save: bool = false
var can_save: bool = false
var upgrades_cost: Array = [10, 20, 30, 60, 100]
var sword_damages: Array = [5, 10, 15, 25, 30, 40]
var speed_upgrades_cost: Array = [5, 10, 20, 30, 60]
var speed_values: Array = [5, 10, 15, 25, 30, 40, 100]
var current_upgrade: int = 0
var upgrade_index: int = 0
var current_speed: int = 0
var speed_index: int = 0
# Referências preenchidas quando a cena do jogo inicia
var chunk_manager: ChunkManager
var inventario: Inventario
var jogador: Node3D


func acionar_derrota() -> void:
	if jogo_encerrado:
		return
	jogo_encerrado = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	jogador_morreu.emit()

func acionar_vitoria() -> void:
	if jogo_encerrado:
		return
	jogo_encerrado = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	vitoria_alcancada.emit()

func reiniciar_partida() -> void:
	jogo_encerrado = false
	get_tree().paused = false
	
	# Verifica se o jogador salvou alguma vez nesta partida e se o arquivo existe
	if salvo_nesta_sessao and FileAccess.file_exists(CAMINHO_SAVE):
		carregar_apos_reinicio = true
		print("[REINÍCIO] Save detectado na sessão. Restaurando último ponto salvo...")
	else:
		# Nenhum save feito neste jogo: reseta tudo do zero (comportamento padrão)
		carregar_apos_reinicio = false
		upgrade_index = 0
		speed_index = 0
		if inventario:
			inventario.itens.clear()
			inventario.chaves_coletadas.clear()
		print("[REINÍCIO] Nenhum save na sessão. Iniciando partida limpa.")
		
	get_tree().reload_current_scene()

func main_menu() -> void:
	jogo_encerrado = false
	get_tree().paused = false
		
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")

# Verifica se existe um arquivo de save criado
func existe_save() -> bool:
	return FileAccess.file_exists(CAMINHO_SAVE)

# Método chamado pela cena principal assim que ela abre
func registrar_referencias(p_chunk_manager: ChunkManager, p_inventario: Inventario, p_jogador: Node3D) -> void:
	chunk_manager = p_chunk_manager
	inventario = p_inventario
	jogador = p_jogador
	
	# Se a transição veio do botão "Carregar Jogo" no menu, executa a restauração agora
	if deve_carregar_save:
		deve_carregar_save = false
		carregar_jogo()

func salvar_jogo() -> void:
	if not chunk_manager or not inventario or not jogador:
		print("[SAVE] Erro: Referências ausentes.")
		return
		
	var pos_real: Vector3 = jogador.global_position + chunk_manager.origem_do_mundo
	
	var dados_save: Dictionary = {
		"semente": chunk_manager.gerador_ruido.semente,
		"posicao_jogador": _vector3_para_dict(pos_real),
		"origem_mundo": _vector3_para_dict(chunk_manager.origem_do_mundo),
		"inventario_itens": inventario.itens,
		"chaves_coletadas": inventario.chaves_coletadas,
		"current_upgrade": current_upgrade,
		"upgrade_index": upgrade_index,
		"current_speed": current_speed,
		"speed_index": speed_index
	}
	
	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.WRITE)
	if arquivo:
		arquivo.store_string(JSON.stringify(dados_save, "\t"))
		arquivo.close()
		salvo_nesta_sessao = true
		print("[SAVE] Jogo salvo e marcado nesta sessão.")

func carregar_jogo() -> void:
	if not existe_save():
		return
		
	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.READ)
	if not arquivo:
		return
		
	var dados_save = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	
	if typeof(dados_save) != TYPE_DICTIONARY:
		return
		
	# 1. Restaura Semente
	if chunk_manager and chunk_manager.gerador_ruido:
		chunk_manager.gerador_ruido.semente = int(dados_save.get("semente", 1337))
		
	# 2. Restaura Inventário e Chaves Coletadas
	if inventario:
		inventario.itens = dados_save.get("inventario_itens", {})
		inventario.chaves_coletadas = dados_save.get("chaves_coletadas", {})
		inventario.inventario_atualizado.emit(inventario.itens)
	
	current_upgrade = int(dados_save.get("current_upgrade", 0))
	upgrade_index = int(dados_save.get("upgrade_index", get_current_upgrade_index()))
	current_speed = int(dados_save.get("current_speed", 0))
	speed_index = int(dados_save.get("speed_index", get_current_speed_index()))
	print("Upgrade Carregado: Custo=", current_upgrade, " | Índice=", upgrade_index)
	if jogador:
		if jogador and jogador.has_method("set_sword_damage"):
			jogador.set_sword_damage(upgrade_index)
		if jogador and jogador.has_method("set_player_speed"):
			jogador.set_player_speed(speed_index)
	
	# 3. Limpa chunks antigos e recria na nova posição
	if chunk_manager and jogador:
		chunk_manager.limpar_chunks_ativos()
		
		var origem_salva := _dict_para_vector3(dados_save.get("origem_mundo", {}))
		var pos_real_salva := _dict_para_vector3(dados_save.get("posicao_jogador", {}))
		
		chunk_manager.origem_do_mundo = origem_salva
		jogador.global_position = pos_real_salva - origem_salva
		
		var cx: int = int(floor(pos_real_salva.x / float(chunk_manager.tamanho_chunk)))
		var cz: int = int(floor(pos_real_salva.z / float(chunk_manager.tamanho_chunk)))
		chunk_manager._atualizar_grelha(cx, cz)
		
		if chunk_manager.mundo_estatico:
			chunk_manager.mundo_estatico.global_position = -chunk_manager.origem_do_mundo
		
	print("[SAVE] Save carregado no mundo!")

func _vector3_para_dict(vec: Vector3) -> Dictionary:
	return {"x": vec.x, "y": vec.y, "z": vec.z}

func _dict_para_vector3(dict: Dictionary) -> Vector3:
	return Vector3(dict.get("x", 0.0), dict.get("y", 0.0), dict.get("z", 0.0))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("save_game"):
		if can_save:
			salvar_jogo()

func get_current_upgrade_index() -> int:
	for i in range(upgrades_cost.size()):
		if upgrades_cost[i] == current_upgrade:
			return i + 1 # Nível 0 tem custo 0 (índice de dano 0). Custo da posição 0 é o nível 1.
	return 0

func get_current_speed_index() -> int:
	for i in range(speed_upgrades_cost.size()):
		if speed_upgrades_cost[i] == current_speed:
			return i + 1 # Nível 0 tem custo 0 (índice de dano 0). Custo da posição 0 é o nível 1.
	return 0

func get_next_upgrade() -> int:
	if upgrade_index < upgrades_cost.size():
		current_upgrade = upgrades_cost[upgrade_index]
		upgrade_index += 1
	return current_upgrade

func get_current_upgrade_cost() -> int:
	if upgrade_index < upgrades_cost.size():
		return upgrades_cost[upgrade_index]
	return -1 # Retorna -1 se já atingiu o nível máximo (MAX)

func get_current_speed_cost() -> int:
	if speed_index < speed_upgrades_cost.size():
		return speed_upgrades_cost[speed_index]
	return -1 # Retorna -1 se já atingiu o nível máximo (MAX)

# Aplica a melhoria e avança para o próximo nível
func aplicar_upgrade() -> void:
	upgrade_index += 1
	
	if jogador and jogador.has_method("set_sword_damage"):
		# Envia o ÍNDICE (ex: 1) e não o valor do dano (ex: 10)
		jogador.set_sword_damage(upgrade_index)

func aplicar_speed() -> void:
	speed_index += 1
	
	if jogador and jogador.has_method("set_player_speed"):
		# Envia o ÍNDICE (ex: 1) e não o valor do dano (ex: 10)
		jogador.set_player_speed(speed_index)
