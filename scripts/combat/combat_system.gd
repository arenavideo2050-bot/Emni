extends Node
## CombatSystem — autoload that owns the player's fighting state.
##
## One place for health, armour, money, the kill count and the two
## combat signals (player died / enemy defeated). The player asks this
## node for damage, enemies report kills here, MissionSystem listens
## for `enemy_defeated` and the HUD mirrors the values.
##
## Pure helpers (`resolve_damage`) are static so tests can check the
## maths without instancing any nodes. See tests/run_tests.gd.

signal health_changed(health: float, max_health: float)
signal armor_changed(armor: float, max_armor: float)
signal money_changed(money: int)
signal player_damaged(amount: float)
signal player_died
signal player_respawned
signal enemy_defeated(encounter_id: String)
signal kills_changed(kills: int)

const MAX_HEALTH := 100.0
const MAX_ARMOR := 100.0
const REGEN_DELAY := 6.0  ## seconds without damage before health regrows
const REGEN_RATE := 4.0  ## health per second
const ARMOR_ABSORB := 0.6  ## share of each hit the armour eats

var health: float = MAX_HEALTH
var armor: float = 0.0
var money: int = 0
var kills: int = 0
var is_dead: bool = false

var _regen_wait: float = 0.0


func _ready() -> void:
	sync_from_save()


## Armour soaks ARMOR_ABSORB of the hit until it is used up; the rest
## reaches health. Always returns both values, clamped at zero.
static func resolve_damage(health_value: float, armor_value: float, amount: float) -> Dictionary:
	var incoming: float = maxf(amount, 0.0)
	var absorbed: float = minf(maxf(armor_value, 0.0), incoming * ARMOR_ABSORB)
	return {
		"health": maxf(health_value - (incoming - absorbed), 0.0),
		"armor": maxf(armor_value - absorbed, 0.0),
	}


## Fresh chapter / new game: full health, saved money and kill count.
func sync_from_save() -> void:
	health = MAX_HEALTH
	armor = 0.0
	is_dead = false
	_regen_wait = 0.0
	money = SaveSystem.get_money()
	kills = SaveSystem.get_kills()
	_emit_all()


func get_max_health() -> float:
	return MAX_HEALTH


func get_max_armor() -> float:
	return MAX_ARMOR


func _emit_all() -> void:
	health_changed.emit(health, MAX_HEALTH)
	armor_changed.emit(armor, MAX_ARMOR)
	money_changed.emit(money)
	kills_changed.emit(kills)


func _process(delta: float) -> void:
	if is_dead:
		return
	if _regen_wait > 0.0:
		_regen_wait = maxf(_regen_wait - delta, 0.0)
		return
	if health < MAX_HEALTH:
		health = minf(health + REGEN_RATE * delta, MAX_HEALTH)
		health_changed.emit(health, MAX_HEALTH)


## Damage the player. Blocking (PlayerCombat._blocking) scales it down.
func damage_player(amount: float, from_position: Vector3 = Vector3.ZERO) -> void:
	if is_dead or amount <= 0.0:
		return
	# Never kill the player while they are reading or watching history.
	if DialogueSystem.is_active or CutscenePlayer.is_playing or UIManager.is_paused:
		return
	var multiplier: float = 1.0
	var combat := get_tree().get_first_node_in_group("player_combat")
	if combat != null and combat.has_method("damage_multiplier"):
		multiplier = float(combat.damage_multiplier(from_position))
	var applied: float = amount * maxf(multiplier, 0.0)
	var result := resolve_damage(health, armor, applied)
	health = float(result["health"])
	armor = float(result["armor"])
	_regen_wait = REGEN_DELAY
	player_damaged.emit(applied)
	health_changed.emit(health, MAX_HEALTH)
	armor_changed.emit(armor, MAX_ARMOR)
	AudioManager.play_impact(0.5)
	if health <= 0.0:
		_die()


func heal_player(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	health = minf(health + amount, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)


func add_armor(amount: float) -> void:
	if amount <= 0.0:
		return
	armor = minf(armor + amount, MAX_ARMOR)
	armor_changed.emit(armor, MAX_ARMOR)


## Try to pay for something (the garage). Returns false if you are short.
func spend_money(amount: int) -> bool:
	if amount <= 0:
		return true
	if money < amount:
		return false
	money -= amount
	SaveSystem.set_money(money)
	money_changed.emit(money)
	return true


func add_money(amount: int) -> void:
	if amount == 0:
		return
	money = maxi(money + amount, 0)
	SaveSystem.set_money(money)
	money_changed.emit(money)


## Called by EnemyFighter when it goes down.
func register_enemy_defeated(encounter_id: String, reward: int = 0) -> void:
	kills += 1
	SaveSystem.add_kill()
	if reward > 0:
		add_money(reward)
	kills_changed.emit(kills)
	enemy_defeated.emit(encounter_id)


## Back on your feet at the chapter spawn point.
func respawn() -> void:
	is_dead = false
	health = MAX_HEALTH
	armor = 0.0
	_regen_wait = 0.0
	_emit_all()
	player_respawned.emit()


func _die() -> void:
	health = 0.0
	armor = 0.0
	is_dead = true
	health_changed.emit(health, MAX_HEALTH)
	armor_changed.emit(armor, MAX_ARMOR)
	player_died.emit()
