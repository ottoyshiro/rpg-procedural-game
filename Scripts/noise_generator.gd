@tool
class_name NoiseGenerator
extends Node

# Parâmetros expostos no Inspector
@export_group("Configurações do Ruído")
@export var semente: int = 1337
@export var escala: float = 0.02
@export_range(1, 8) var oitavas: int = 4
@export var persistencia: float = 0.5
@export var lacunaridade: float = 2.0
@export var altura_maxima: float = 20.0

@export_group("Redistribuição de Altura")
# Defina um recurso Curve no Inspector (0.0 a 1.0)
@export var curva_altura: Curve

var _noise: FastNoiseLite

func _ready() -> void:
	configurar_ruido()

func configurar_ruido() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = semente
	_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = oitavas
	_noise.fractal_gain = persistencia
	_noise.fractal_lacunarity = lacunaridade
	_noise.frequency = escala

# Recebe coordenadas globais e devolve a altura (não sabe o que é chunk nem malha)
func obter_altura_global(gx: float, gz: float) -> float:
	if _noise == null:
		configurar_ruido()
		
	# FastNoiseLite devolve valores no intervalo [-1, 1]
	var valor_bruto: float = _noise.get_noise_2d(gx, gz)
	
	# Normalizar para o intervalo [0, 1]
	var normalizado: float = (valor_bruto + 1.0) / 2.0
	
	# Aplicar curva de redistribuição se estiver atribuída
	if curva_altura:
		normalizado = curva_altura.sample(normalizado)
		
	return normalizado * altura_maxima
