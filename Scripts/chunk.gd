@tool
class_name Chunk
extends MeshInstance3D

@export var tamanho_chunk: int = 64
@export var gerador_ruido: NoiseGenerator

# Coordenadas do chunk (cx, cz)
var chunk_x: int = 0
var chunk_z: int = 0

func _ready() -> void:
	#if gerador_ruido:
		#gerar_chunk(0, 0)
	pass

func gerar_chunk(cx: int, cz: int) -> void:
	chunk_x = cx
	chunk_z = cz
	
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Matriz local para armazenar alturas e otimizar acessos
	var grelha_alturas := []
	for x in range(tamanho_chunk + 1):
		var linha := []
		for z in range(tamanho_chunk + 1):
			# Conta da coordenada global: gx = cx * TAMANHO + x
			var gx: float = float(cx * tamanho_chunk + x)
			var gz: float = float(cz * tamanho_chunk + z)
			var altura: float = gerador_ruido.obter_altura_global(gx, gz)
			linha.append(altura)
		grelha_alturas.append(linha)
		
	# Construção dos triângulos da malha
	for x in range(tamanho_chunk):
		for z in range(tamanho_chunk):
			var y00: float = grelha_alturas[x][z]
			var y10: float = grelha_alturas[x + 1][z]
			var y01: float = grelha_alturas[x][z + 1]
			var y11: float = grelha_alturas[x + 1][z + 1]
			
			var v00 := Vector3(x, y00, z)
			var v10 := Vector3(x + 1, y10, z)
			var v01 := Vector3(x, y01, z + 1)
			var v11 := Vector3(x + 1, y11, z + 1)
			
			# Triângulo 1
			_adicionar_triangulo(st, v00, v10, v01)
			# Triângulo 2
			_adicionar_triangulo(st, v10, v11, v01)

	# Calcular normais para iluminação correta
	st.generate_normals()
	
	# Atribuir a malha gerada
	mesh = st.commit()
	
	# Criar colisor estático para o jogador poder caminhar
	_gerar_colisao()

func _adicionar_triangulo(st: SurfaceTool, v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	# Determinar a cor com base nas 4 faixas de altura
	var altura_media: float = (v1.y + v2.y + v3.y) / 3.0
	var cor: Color = _obter_cor_da_faixa(altura_media)
	
	st.set_color(cor)
	st.add_vertex(v1)
	
	st.set_color(cor)
	st.add_vertex(v2)
	
	st.set_color(cor)
	st.add_vertex(v3)

func _obter_cor_da_faixa(altura: float) -> Color:
	var h_max: float = gerador_ruido.altura_maxima if gerador_ruido else 20.0
	var proporcao: float = altura / h_max

	# 4 Faixas obrigatórias: Água, Areia, Campo, Rocha
	if proporcao < 0.2:
		return Color(0.15, 0.45, 0.85) # Água (Azul)
	elif proporcao < 0.32:
		return Color(0.85, 0.75, 0.45) # Areia (Bege)
	elif proporcao < 0.7:
		return Color(0.25, 0.65, 0.25) # Campo (Verde)
	else:
		return Color(0.5, 0.5, 0.5)    # Rocha (Cinzento)

func _gerar_colisao() -> void:
	create_trimesh_collision()
