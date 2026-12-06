class_name CaveGenerator
extends MeshInstance3D

@export_group("Dimensões do Teto")
@export var altura_minima: float = 4.0      # Altura mínima para o jogador caminhar sem bater a cabeça
@export var variacao_teto: float = 20.0     # Amplitude máxima do teto (cria abóbadas altas e afundamentos)
@export var intensidade_detalhes: float = 0.5 # Intensidade das saliências/estalactites rochosas

@export_group("Autômato Celular")
@export var largura: int = 60
@export var comprimento: int = 60
@export_range(0, 100) var percentagem_parede_inicial: int = 47
@export var iteracoes_moore: int = 4
@export var tamanho_minimo_caverna: int = 50

var _ruido_macro: FastNoiseLite
var _ruido_micro: FastNoiseLite
var grelha: Array = []
var _rng := RandomNumberGenerator.new()

func gerar_caverna(semente: int, posicao_global: Vector3) -> void:
	_rng.seed = semente
	global_position = posicao_global
	
	_configurar_ruidos(semente)
	_inicializar_grelha()
	
	for i in range(iteracoes_moore):
		_passo_automato_celular()
		
	_limpar_regioes_pequenas()
	_remover_pontas_diagonais()
	_criar_entrada_superficie()
	
	_gerar_malha_3d()

func _configurar_ruidos(semente: int) -> void:
	# 1. Ruído Macro: Cria grandes abóbadas, domos e variações de altura expressivas
	_ruido_macro = FastNoiseLite.new()
	_ruido_macro.seed = semente + 101
	_ruido_macro.noise_type = FastNoiseLite.TYPE_PERLIN
	_ruido_macro.fractal_type = FastNoiseLite.FRACTAL_FBM
	_ruido_macro.fractal_octaves = 4
	_ruido_macro.frequency = 0.035

	# 2. Ruído Micro: Cria textura rochosa e pontas (estalactites)
	_ruido_micro = FastNoiseLite.new()
	_ruido_micro.seed = semente + 202
	_ruido_micro.noise_type = FastNoiseLite.TYPE_CELLULAR
	_ruido_micro.frequency = 0.12

# Calcula a altura orgânica do teto em cada vértice da malha
func _obter_altura_vertice(vx: int, vz: int) -> float:
	# Amostragem macro (0.0 a 1.0)
	var macro = (_ruido_macro.get_noise_2d(float(vx), float(vz)) + 1.0) * 0.5
	# Amostragem micro (-1.0 a 1.0)
	var micro = _ruido_micro.get_noise_2d(float(vx), float(vz))
	
	# Soma da altura base + abóbadas macro + textura micro
	var altura_final = altura_minima + (macro * variacao_teto) + (micro * intensidade_detalhes)
	
	# Garante altura mínima segura para locomoção
	return max(altura_minima, altura_final)

func _inicializar_grelha() -> void:
	grelha.clear()
	for x in range(largura):
		var linha := []
		for z in range(comprimento):
			if x == 0 or x == largura - 1 or z == 0 or z == comprimento - 1:
				linha.append(1)
			else:
				var eh_parede: int = 1 if _rng.randi_range(1, 100) <= percentagem_parede_inicial else 0
				linha.append(eh_parede)
		grelha.append(linha)

func _passo_automato_celular() -> void:
	var nova_grelha := []
	for x in range(largura):
		var linha := []
		for z in range(comprimento):
			if x == 0 or x == largura - 1 or z == 0 or z == comprimento - 1:
				linha.append(1)
				continue
				
			var vizinhos: int = _contar_vizinhos_parede(x, z)
			if vizinhos > 4:
				linha.append(1)
			elif vizinhos < 4:
				linha.append(0)
			else:
				linha.append(grelha[x][z])
		nova_grelha.append(linha)
	grelha = nova_grelha

func _contar_vizinhos_parede(cx: int, cz: int) -> int:
	var contador: int = 0
	for x in range(cx - 1, cx + 2):
		for z in range(cz - 1, cz + 2):
			if x == cx and z == cz:
				continue
			if x >= 0 and x < largura and z >= 0 and z < comprimento:
				contador += grelha[x][z]
			else:
				contador += 1
	return contador

func _limpar_regioes_pequenas() -> void:
	var visitado := []
	for x in range(largura):
		var linha_v := []
		linha_v.resize(comprimento)
		linha_v.fill(false)
		visitado.append(linha_v)
		
	var regioes_vazias := []
	for x in range(largura):
		for z in range(comprimento):
			if grelha[x][z] == 0 and not visitado[x][z]:
				var regiao: Array[Vector2i] = _flood_fill(x, z, visitado)
				regioes_vazias.append(regiao)
				
	for regiao in regioes_vazias:
		if regiao.size() < tamanho_minimo_caverna:
			for celula in regiao:
				grelha[celula.x][celula.y] = 1

func _flood_fill(inicio_x: int, inicio_z: int, visitado: Array) -> Array[Vector2i]:
	var regiao: Array[Vector2i] = []
	var fila: Array[Vector2i] = [Vector2i(inicio_x, inicio_z)]
	visitado[inicio_x][inicio_z] = true
	
	while fila.size() > 0:
		var atual: Vector2i = fila.pop_front()
		regiao.append(atual)
		
		var direcoes := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		for d in direcoes:
			var nx: int = atual.x + d.x
			var nz: int = atual.y + d.y
			if nx >= 0 and nx < largura and nz >= 0 and nz < comprimento:
				if grelha[nx][nz] == 0 and not visitado[nx][nz]:
					visitado[nx][nz] = true
					fila.append(Vector2i(nx, nz))
					
	return regiao

func _remover_pontas_diagonais() -> void:
	for x in range(largura - 1):
		for z in range(comprimento - 1):
			if grelha[x][z] == 1 and grelha[x+1][z+1] == 1 and grelha[x+1][z] == 0 and grelha[x][z+1] == 0:
				grelha[x+1][z] = 1
			elif grelha[x][z] == 0 and grelha[x+1][z+1] == 0 and grelha[x+1][z] == 1 and grelha[x][z+1] == 1:
				grelha[x+1][z] = 0

func _criar_entrada_superficie() -> void:
	var centro_z: int = int(comprimento / 2.0)
	for x in range(0, int(largura / 2.0)):
		for z in range(centro_z - 1, centro_z + 2):
			if z >= 0 and z < comprimento:
				grelha[x][z] = 0
				
		if x > 3 and grelha[x + 1][centro_z] == 0:
			break

func _gerar_malha_3d() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	for x in range(largura):
		for z in range(comprimento):
			var h00 = _obter_altura_vertice(x, z)
			var h10 = _obter_altura_vertice(x + 1, z)
			var h01 = _obter_altura_vertice(x, z + 1)
			var h11 = _obter_altura_vertice(x + 1, z + 1)
			
			if grelha[x][z] == 0:
				# Piso no chão (y = 0)
				_adicionar_piso(st, Vector3(x, 0, z))
				# Teto do caminho (Renderizado para ser visto do interior)
				_adicionar_teto_interior(st, x, z, h00, h10, h01, h11)
				# Laje superior exterior (Sólida de fora)
				#_adicionar_teto_exterior(st, x, z, h00, h10, h01, h11)
			else:
				# Paredes verticais ajustadas à altura variável do teto
				_adicionar_paredes_visiveis(st, x, z)

	st.generate_normals()
	mesh = st.commit()
	
	# Material com CULL_DISABLED garante que NENHUMA face fique invisível/aberta
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.19, 0.17)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	
	create_trimesh_collision()

func _adicionar_piso(st: SurfaceTool, pos: Vector3) -> void:
	_quad(st, pos + Vector3(0, 0, 1), pos + Vector3(0, 0, 0), pos + Vector3(1, 0, 1), pos + Vector3(1, 0, 0))

func _adicionar_teto_interior(st: SurfaceTool, x: int, z: int, h00: float, h10: float, h01: float, h11: float) -> void:
	var v0 := Vector3(x, h00, z)
	var v1 := Vector3(x + 1, h10, z)
	var v2 := Vector3(x, h01, z + 1)
	var v3 := Vector3(x + 1, h11, z + 1)
	
	# Renderiza os triângulos do teto virados para baixo
	_quad(st, v0, v2, v1, v3)

func _adicionar_teto_exterior(st: SurfaceTool, x: int, z: int, h00: float, h10: float, h01: float, h11: float) -> void:
	var esp: float = 1.5
	var v0 := Vector3(x, h00 + esp, z)
	var v1 := Vector3(x + 1, h10 + esp, z)
	var v2 := Vector3(x, h01 + esp, z + 1)
	var v3 := Vector3(x + 1, h11 + esp, z + 1)
	
	_quad(st, v0, v1, v2, v3)

func _adicionar_paredes_visiveis(st: SurfaceTool, x: int, z: int) -> void:
	# Esquerda (X-)
	if x > 0 and grelha[x - 1][z] == 0:
		var h_tras = _obter_altura_vertice(x, z)
		var h_frente = _obter_altura_vertice(x, z + 1)
		_quad(st, Vector3(x, 0, z + 1), Vector3(x, h_frente, z + 1), Vector3(x, 0, z), Vector3(x, h_tras, z))
		
	# Direita (X+)
	if x < largura - 1 and grelha[x + 1][z] == 0:
		var h_tras = _obter_altura_vertice(x + 1, z)
		var h_frente = _obter_altura_vertice(x + 1, z + 1)
		_quad(st, Vector3(x + 1, 0, z), Vector3(x + 1, h_tras, z), Vector3(x + 1, 0, z + 1), Vector3(x + 1, h_frente, z + 1))
		
	# Trás (Z-)
	if z > 0 and grelha[x][z - 1] == 0:
		var h_esq = _obter_altura_vertice(x, z)
		var h_dir = _obter_altura_vertice(x + 1, z)
		_quad(st, Vector3(x, 0, z), Vector3(x, h_esq, z), Vector3(x + 1, 0, z), Vector3(x + 1, h_dir, z))
		
	# Frente (Z+)
	if z < comprimento - 1 and grelha[x][z + 1] == 0:
		var h_esq = _obter_altura_vertice(x, z + 1)
		var h_dir = _obter_altura_vertice(x + 1, z + 1)
		_quad(st, Vector3(x + 1, 0, z + 1), Vector3(x + 1, h_dir, z + 1), Vector3(x, 0, z + 1), Vector3(x, h_esq, z + 1))

func _quad(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	st.add_vertex(v0)
	st.add_vertex(v1)
	st.add_vertex(v2)
	
	st.add_vertex(v2)
	st.add_vertex(v1)
	st.add_vertex(v3)
