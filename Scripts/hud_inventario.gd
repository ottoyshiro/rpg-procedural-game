class_name HUDInventario
extends CanvasLayer

@export var inventario: Inventario

# Rótulo de texto no seu CanvasLayer
@onready var label_itens: Label = $Control/MarginContainer/VBoxContainer/LabelCristais

func _ready() -> void:
	if inventario:
		# Conecta ao sinal de atualização do inventário
		inventario.inventario_atualizado.connect(_on_inventario_atualizado)
		_atualizar_texto_hud(inventario.itens)

func _on_inventario_atualizado(novos_itens: Dictionary) -> void:
	_atualizar_texto_hud(novos_itens)

func _atualizar_texto_hud(itens_dict: Dictionary) -> void:
	if not label_itens:
		return
		
	if itens_dict.is_empty():
		label_itens.text = "Cristais: 0"
		return
		
	var texto: String = "Cristais: "
	for tipo in itens_dict.keys():
		texto += "%d\n" % [itens_dict[tipo]]
		
	label_itens.text = texto
