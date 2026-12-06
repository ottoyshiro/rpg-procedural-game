class_name Enemy
extends CharacterBody3D

signal enemy_dead

const SPEED = 3.5
const JUMP_VELOCITY = 4.5
const ALCANCE_DETECCAO = 12.0      # Distância para começar a seguir
const ALCANCE_DESISTENCIA = 10.0   # Distância para desistir (evita ficar travado na borda)

@export var MAX_HEALTH: int = 40
@export var dano_ataque: int = 20
@export var intervalo_ataque: float = 1.2

var current_health: int = MAX_HEALTH
var chave_inimigo: String = ""
var esta_morto: bool = false
var perseguindo: bool = false
var jogador_no_alcance: Node3D = null
var timer_ataque: float = 0.0

@onready var health_bar = $HealthBar3D/HealthBar2D/ProgressBar
@onready var area_ataque: Area3D = $AreaAtaque

func inicializar(chave_unica: String) -> void:
	chave_inimigo = chave_unica

func _ready() -> void:
	health_bar.max_value = MAX_HEALTH
	health_bar.value = current_health
	
	if area_ataque:
		area_ataque.body_entered.connect(_on_area_ataque_body_entered)
		area_ataque.body_exited.connect(_on_area_ataque_body_exited)

func _physics_process(delta: float) -> void:
	if esta_morto or NewAutoloadScript.jogo_encerrado:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	var alvo: Node3D = _obter_jogador()
	if alvo:
		# Calcula apenas a distância horizontal (X e Z)
		var pos_inimigo_2d := Vector2(global_position.x, global_position.z)
		var pos_alvo_2d := Vector2(alvo.global_position.x, alvo.global_position.z)
		var distancia := pos_inimigo_2d.distance_to(pos_alvo_2d)
		
		# Ativa ou desativa a perseguição com margem de histerese
		if not perseguindo and distancia <= ALCANCE_DETECCAO:
			perseguindo = true
		elif perseguindo and distancia > ALCANCE_DESISTENCIA:
			perseguindo = false
			jogador_no_alcance = null

		if perseguindo and distancia > 1.2:
			var direcao := (alvo.global_position - global_position).normalized()
			velocity.x = direcao.x * SPEED
			velocity.z = direcao.z * SPEED
			
			var ponto_olhar := Vector3(alvo.global_position.x, global_position.y, alvo.global_position.z)
			if not global_position.is_equal_approx(ponto_olhar):
				look_at(ponto_olhar, Vector3.UP)
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			velocity.z = move_toward(velocity.z, 0, SPEED)
	else:
		perseguindo = false
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

	if timer_ataque > 0:
		timer_ataque -= delta
		
	if jogador_no_alcance and timer_ataque <= 0:
		_atacar_jogador(jogador_no_alcance)
		timer_ataque = intervalo_ataque

func _obter_jogador() -> Node3D:
	if NewAutoloadScript.jogador and is_instance_valid(NewAutoloadScript.jogador):
		return NewAutoloadScript.jogador
	var jogadores := get_tree().get_nodes_in_group("player")
	if jogadores.size() > 0:
		return jogadores[0]
	return null

func _on_area_ataque_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		jogador_no_alcance = body
		if timer_ataque <= 0:
			_atacar_jogador(body)
			timer_ataque = intervalo_ataque

func _on_area_ataque_body_exited(body: Node3D) -> void:
	if body == jogador_no_alcance:
		jogador_no_alcance = null

func _atacar_jogador(alvo: Node3D) -> void:
	if alvo.has_method("receber_dano"):
		alvo.receber_dano(dano_ataque)
	elif alvo.has_method("take_damage"):
		alvo.take_damage(dano_ataque)

func take_damage(damage: int) -> void:
	if esta_morto:
		return
		
	current_health -= damage
	health_bar.value = current_health
	is_dead()

func is_dead() -> bool:
	if current_health <= 0 and not esta_morto:
		esta_morto = true
		perseguindo = false
		enemy_dead.emit()
		NewAutoloadScript.inimigo_morto.emit(chave_inimigo)
		self.queue_free.call_deferred()
		return true
	return false
