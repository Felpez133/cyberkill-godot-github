extends "res://Enemies/enemy_tank.gd"
## CYBORG (Enemies/enemy_cyborg.tscn) — inimigo base + ataque à distância.
##
## Reaproveita o sistema de tiro do tanque (alcance, intervalo, pausa de ataque, projétil
## Enemies/enemy_bullet.tscn, animação "attack"), mas com TIRO SÓ HORIZONTAL:
##  - a direção do tiro olha apenas o eixo X do jogador: jogador à direita = tiro reto para a direita;
##    à esquerda = reto para a esquerda. A altura do jogador NÃO muda a trajetória (nada de mira
##    diagonal), então dá para desviar pulando;
##  - o tiro só sai com o jogador dentro do alcance horizontal e de uma faixa vertical
##    ("Max Vertical Offset"), para o Cyborg não atirar em quem está em outro andar;
##  - a animação "attack" usa os 3 primeiros quadros de sprites/inimigos/cyborg/Attack.png (o tiro
##    horizontal, rifle apontado para a frente); o quadro 2 mostra o clarão e é nele que o projétil sai
##    (Shoot Windup ~0,14 s com 8 quadros por segundo).
## O intervalo entre tiros (Shoot Interval) é maior que o do tanque.

@export_group("Tiro horizontal")
## Ponta do cano em relação ao centro do quadro do sprite, virado para a direita (medido na arte).
## Ao virar para a esquerda o x é espelhado automaticamente.
@export var muzzle_from_sprite_center: Vector2 = Vector2(8.7, 3.3)
## Diferença máxima de altura (px) entre o cano e o jogador para o Cyborg atirar.
@export var max_vertical_offset: float = 170.0


func _ready() -> void:
	super()
	# Não atira assim que o jogador aparece: espera um pouco.
	shoot_cooldown = shoot_interval * 0.5


## Só atira se o jogador estiver perto na horizontal, numa altura razoável e sem parede no meio.
func _can_see_player() -> bool:
	if recoil_timer > 0.0 or not is_instance_valid(player):
		return false
	var target := _player_center()
	var from := _muzzle_position()
	var distance_x := absf(target.x - from.x)
	if distance_x > shoot_range or absf(target.y - from.y) > max_vertical_offset:
		return false
	if not need_line_of_sight:
		return true
	# O projétil viaja na altura do cano: confere se há parede/chão nesse caminho horizontal.
	var direction_x := signf(target.x - from.x)
	if direction_x == 0.0:
		direction_x = face_direction
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(direction_x * distance_x, 0.0), 1)
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider = hit.get("collider")
	return collider == player or (collider is Node and (collider as Node).is_in_group("enemy"))


## Projétil sempre horizontal (x do jogador), nunca na diagonal.
func _fire() -> void:
	if not is_instance_valid(player):
		return
	var origin := _muzzle_position()
	var direction_x := signf(_player_center().x - global_position.x)
	if direction_x == 0.0:
		direction_x = face_direction
	var bullet := BULLET_SCENE.instantiate()
	bullet.direction = Vector2(direction_x, 0.0)
	bullet.speed = bullet_speed
	bullet.damage = bullet_damage
	# Primeiro entra na cena, depois posiciona (vale para cenas cuja raiz não fica em 0,0).
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = origin


## O cano acompanha o sprite virado para um lado ou para o outro.
func _muzzle_position() -> Vector2:
	var side := 1.0 if face_direction >= 0.0 else -1.0
	var sprite_origin := animated_sprite.position if animated_sprite != null else Vector2(0.0, -25.0)
	return global_position + sprite_origin + Vector2(muzzle_from_sprite_center.x * side, muzzle_from_sprite_center.y)
