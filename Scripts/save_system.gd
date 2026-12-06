class_name SaveSystem
extends Node

const CAMINHO_SAVE: String = "user://savegame.json"

@export var chunk_manager: ChunkManager
@export var inventario: Inventario
@export var jogador: Node3D

func salvar_jogo() -> void:
	if not chunk_manager or not inventario or not jogador:
		print("[SAVE] Erro: Referências de nós ausentes!")
		return
		
	# Calcula a posição real do jogador considerando o deslocamento do Floating Origin
	var pos_real: Vector3 = jogador.global_position + chunk_manager.origem_do_mundo
	
	var dados_save: Dictionary = {
		"semente": chunk_manager.gerador_ruido.semente,
		"posicao_jogador": _vector3_para_dict(pos_real),
		"origem_mundo": _vector3_para_dict(chunk_manager.origem_do_mundo),
		"inventario_itens": inventario.itens,
		"chaves_coletadas": inventario.chaves_coletadas
	}
	
	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.WRITE)
	if arquivo:
		var texto_json: String = JSON.stringify(dados_save, "\t")
		arquivo.store_string(texto_json)
		arquivo.close()
		
		# Caminho absoluto real no sistema operacional
		var caminho_absoluto := ProjectSettings.globalize_path(CAMINHO_SAVE)
		print("[SAVE] Jogo salvo com sucesso em: ", caminho_absoluto)
	else:
		print("[SAVE] Erro ao abrir o arquivo para escrita. Código: ", FileAccess.get_open_error())

func carregar_jogo() -> void:
	if not FileAccess.file_exists(CAMINHO_SAVE):
		print("[SAVE] Nenhum arquivo de save encontrado.")
		return
		
	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.READ)
	if not arquivo:
		return
		
	var conteudo: String = arquivo.get_as_text()
	arquivo.close()
	
	var dados_save = JSON.parse_string(conteudo)
	if typeof(dados_save) != TYPE_DICTIONARY:
		print("[SAVE] Erro: Estrutura do arquivo JSON inválida.")
		return
		
	# 1. Restaura Semente
	if chunk_manager and chunk_manager.gerador_ruido:
		chunk_manager.gerador_ruido.semente = int(dados_save.get("semente", 1337))
		
	# 2. Restaura Inventário e Chaves Coletadas PRIMEIRO
	if inventario:
		inventario.itens = dados_save.get("inventario_itens", {})
		inventario.chaves_coletadas = dados_save.get("chaves_coletadas", {})
		inventario.inventario_atualizado.emit(inventario.itens)
		
	# 3. LIMPA OS CHUNKS EXISTENTES NA CENA
	if chunk_manager:
		chunk_manager.limpar_chunks_ativos()
		
	# 4. Restaura Floating Origin e Posição do Jogador
	if chunk_manager and jogador:
		var origem_salva := _dict_para_vector3(dados_save.get("origem_mundo", {}))
		var pos_real_salva := _dict_para_vector3(dados_save.get("posicao_jogador", {}))
		
		chunk_manager.origem_do_mundo = origem_salva
		jogador.global_position = pos_real_salva - origem_salva
		
		# Recria os chunks do zero ao redor da nova posição.
		# Como o inventario.chaves_coletadas já está carregado, os itens coletados serão ignorados.
		var cx: int = int(floor(pos_real_salva.x / float(chunk_manager.tamanho_chunk)))
		var cz: int = int(floor(pos_real_salva.z / float(chunk_manager.tamanho_chunk)))
		chunk_manager._atualizar_grelha(cx, cz)
		
	print("[SAVE] Jogo carregado com sucesso!")

# --- Funções Auxiliares de Conversão para JSON ---

func _vector3_para_dict(vec: Vector3) -> Dictionary:
	return {"x": vec.x, "y": vec.y, "z": vec.z}

func _dict_para_vector3(dict: Dictionary) -> Vector3:
	return Vector3(
		dict.get("x", 0.0),
		dict.get("y", 0.0),
		dict.get("z", 0.0)
	)
