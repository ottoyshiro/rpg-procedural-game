class_name Inventario
extends Node

# Emitido sempre que a quantidade de qualquer item muda
signal inventario_atualizado(itens: Dictionary)

# Dicionário com a quantidade acumulada de cada tipo (ex: {"Cristal": 5, "Moeda": 10})
var itens: Dictionary = {}

# Dicionário/Set com as chaves únicas de itens já coletados pelo mundo
# Essencial para o Passo 7 (Persistência em JSON)
var chaves_coletadas: Dictionary = {}

func _ready() -> void:
	# Conecta todos os itens que emitirem o sinal 'item_coletado' no grupo
	_conectar_itens_existentes()

func registrar_item_coletado(chave_item: String, tipo_item: String, quantidade: int) -> void:
	# 1. Marca a chave do item como coletada
	chaves_coletadas[chave_item] = true
	
	# 2. Incrementa a quantidade no inventário
	if not itens.has(tipo_item):
		itens[tipo_item] = 0
	itens[tipo_item] += quantidade
	
	print("Item coletado: ", tipo_item, " x", quantidade, " | Chave: ", chave_item)
	
	# 3. Notifica a UI via Sinal
	inventario_atualizado.emit(itens)

func obter_quantidade(tipo_item: String) -> int:
	return itens.get(tipo_item, 0)

# Verifica se um item específico já foi pego anteriormente
func item_ja_coletado(chave_item: String) -> bool:
	return chaves_coletadas.has(chave_item)

# Remove uma quantidade específica do item. Retorna true se teve sucesso ou false se não tinha o suficiente.
func remover_item(tipo_item: String, quantidade: int) -> bool:
	var qtd_atual: int = obter_quantidade(tipo_item)
	
	# Verifica se o jogador tem quantidade suficiente
	if qtd_atual >= quantidade:
		itens[tipo_item] = qtd_atual - quantidade
		
		# Notifica a UI para atualizar o contador na tela
		inventario_atualizado.emit(itens)
		return true
	else:
		print("Quantidade insuficiente de: ", tipo_item)
		return false

# Força a quantidade de um item para testes
func definir_quantidade(tipo_item: String, quantidade: int) -> void:
	itens[tipo_item] = quantidade
	inventario_atualizado.emit(itens)
	print("[TESTE] ", tipo_item, " definido para: ", quantidade)

# Tecla de atalho para teste (F1 adiciona 10 cristais)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			var atual: int = obter_quantidade("Cristal")
			definir_quantidade("Cristal", atual + 10)

func _conectar_itens_existentes() -> void:
	# Se houver itens manuais colocados na cena
	for item in get_tree().get_nodes_in_group("ItensColetaveis"):
		if item is ItemColetavel and not item.item_coletado.is_connected(registrar_item_coletado):
			item.item_coletado.connect(registrar_item_coletado)

# Adiciona itens diretamente ao inventário (ideal para recompensas de missão, loja ou crafting)
func adicionar_item(tipo_item: String, quantidade: int) -> void:
	if quantidade <= 0:
		return
		
	if not itens.has(tipo_item):
		itens[tipo_item] = 0
		
	itens[tipo_item] += quantidade
	print("Item recebido: ", tipo_item, " x", quantidade)
	
	# Notifica o HUD para atualizar o contador na tela imediatamente
	inventario_atualizado.emit(itens)
