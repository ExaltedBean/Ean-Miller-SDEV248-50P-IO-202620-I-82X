extends Node2D

# ==========================================
# SCENE RESOURCES
# ==========================================

@export var projectile_scene: PackedScene

@export var boulder_scene: PackedScene = preload(
	"res://Functionality Scenes/boulder.tscn"
)


# ==========================================
# PROJECTILE SETTINGS
# ==========================================

@export var projectile_speed: float = 300.0
@export var wave_delay: float = 0.6
@export var sweep_delay: float = 0.18

@export var scattered_wave_count: int = 4
@export var scattered_projectiles_per_wave: int = 5

@export var projectile_travel_time: float = 3.0

@export var idle_before_attack: float = 0.75
@export var idle_after_attack: float = 0.5


# ==========================================
# PHASE SETTINGS
# ==========================================

@export var vulnerability_duration: float = 12.0
@export var recovery_duration: float = 1.5

@export var boulder_landing_timeout: float = 3.0
@export var boulder_settle_speed: float = 35.0
@export var boulder_lifetime: float = 20.0

@export var victory_delay: float = 2.0


# ==========================================
# VICTORY CUTSCENE
# ==========================================

@export_file("*.tscn")
var victory_cutscene_path: String = (
	"res://Cutscenes/victory_cutscene.tscn"
)


# ==========================================
# NODE REFERENCES
# ==========================================

@onready var boss = $EternalWarden

@onready var safe_position: Marker2D = (
	$BossPositions/SafePosition
)

@onready var vulnerable_position_1: Marker2D = (
	$BossPositions/VulnerablePosition
)

@onready var vulnerable_position_2: Marker2D = (
	$BossPositions/VulnerablePosition2
)

@onready var boulder_spawn_1: Marker2D = $BoulderSpawn
@onready var boulder_spawn_2: Marker2D = $BoulderSpawn2

@onready var projectile_spawns: Node2D = $ProjectileSpawns
@onready var projectile_container: Node2D = $ProjectileContainer


# ==========================================
# STATE
# ==========================================

var encounter_running: bool = true
var phase_token: int = 0
var current_pattern: int = 0

var active_boulder: RigidBody2D = null

var random_generator := RandomNumberGenerator.new()


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	random_generator.randomize()

	boss.boss_defeated.connect(_on_boss_defeated)
	boss.vulnerability_ended.connect(_on_vulnerability_ended)

	boss.global_position = safe_position.global_position

	start_attack_phase()


# ==========================================
# HELPERS
# ==========================================

func is_phase_valid(token: int) -> bool:
	return (
		encounter_running
		and token == phase_token
		and is_inside_tree()
	)


func wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(
		maxf(seconds, 0.01)
	).timeout


# ==========================================
# ATTACK PHASE
# ==========================================

func start_attack_phase() -> void:
	if not encounter_running:
		return

	phase_token += 1
	var token: int = phase_token

	boss.set_vulnerable(false)

	# Move while hidden.
	boss.hide_after_teleport()
	boss.global_position = safe_position.global_position

	# Reappear at the ceiling.
	boss.show_before_teleport()

	await boss.play_animation_and_wait("teleport_arrive")

	if not is_phase_valid(token):
		return

	boss.play_idle()

	await wait_seconds(idle_before_attack)

	if not is_phase_valid(token):
		return

	# Start attack animation and projectile barrage.
	boss.start_attack_animation()

	current_pattern = (current_pattern % 3) + 1

	match current_pattern:
		1:
			await alternating_rain(token)
		2:
			await sweeping_rain(token)
		3:
			await scattered_barrage(token)

	if not is_phase_valid(token):
		return

	# Allow projectiles to finish descending.
	# The boss independently returns to idle
	# when its attack animation finishes.
	await wait_seconds(projectile_travel_time)

	if not is_phase_valid(token):
		return

	# Briefly remain idle before departing.
	boss.play_idle()

	await wait_seconds(idle_after_attack)

	if not is_phase_valid(token):
		return

	await boss.play_animation_and_wait("teleport_leave")

	if not is_phase_valid(token):
		return

	boss.hide_after_teleport()

	start_vulnerability_phase()


# ==========================================
# PROJECTILE SPAWNING
# ==========================================

func spawn_projectile(number: int) -> void:
	if not encounter_running:
		return

	if projectile_scene == null:
		push_error("BossArena Projectile Scene is not assigned!")
		return

	var marker := projectile_spawns.get_node_or_null(
		"Spawn" + str(number)
	)

	if marker == null:
		push_warning("Missing Spawn" + str(number))
		return

	var projectile = projectile_scene.instantiate()

	projectile_container.add_child(projectile)

	projectile.global_position = marker.global_position
	projectile.rotation_degrees = 90.0
	projectile.speed = projectile_speed


func spawn_wave(numbers: Array) -> void:
	for number in numbers:
		spawn_projectile(int(number))


# ==========================================
# PATTERN 1: ALTERNATING
# ==========================================

func alternating_rain(token: int) -> void:
	spawn_wave([1, 3, 5, 7, 9, 11])

	await wait_seconds(wave_delay)

	if not is_phase_valid(token):
		return

	spawn_wave([2, 4, 6, 8, 10, 12])

	await wait_seconds(wave_delay)


# ==========================================
# PATTERN 2: SWEEPING
# ==========================================

func sweeping_rain(token: int) -> void:
	for number in range(1, 13):
		if not is_phase_valid(token):
			return

		spawn_projectile(number)

		await wait_seconds(sweep_delay)


# ==========================================
# PATTERN 3: SCATTERED
# ==========================================

func scattered_barrage(token: int) -> void:
	for wave in range(scattered_wave_count):
		if not is_phase_valid(token):
			return

		var available: Array = []

		for number in range(1, 13):
			available.append(number)

		available.shuffle()

		var count: int = mini(
			scattered_projectiles_per_wave,
			available.size()
		)

		for index in range(count):
			spawn_projectile(available[index])

		await wait_seconds(wave_delay)


# ==========================================
# PROJECTILE CLEANUP
# ==========================================

func clear_projectiles() -> void:
	for projectile in projectile_container.get_children():
		projectile.queue_free()


# ==========================================
# VULNERABILITY PHASE
# ==========================================

func start_vulnerability_phase() -> void:
	if not encounter_running:
		return

	phase_token += 1
	var token: int = phase_token

	clear_projectiles()

	var selected_pair: int = random_generator.randi_range(1, 2)

	var boss_marker: Marker2D
	var boulder_marker: Marker2D

	if selected_pair == 1:
		boss_marker = vulnerable_position_1
		boulder_marker = boulder_spawn_1
	else:
		boss_marker = vulnerable_position_2
		boulder_marker = boulder_spawn_2

	# Move while invisible.
	boss.global_position = boss_marker.global_position

	# Reappear with arrival animation.
	boss.show_before_teleport()

	await boss.play_animation_and_wait("teleport_arrive")

	if not is_phase_valid(token):
		return

	boss.play_idle()

	spawn_boss_boulder(boulder_marker)

	await wait_for_boulder_landing(token)

	if not is_phase_valid(token):
		return

	boss.set_vulnerable(true)

	await wait_seconds(vulnerability_duration)

	if not is_phase_valid(token):
		return

	end_vulnerability_phase()


# ==========================================
# BOULDER SPAWNING
# ==========================================

func spawn_boss_boulder(marker: Marker2D) -> void:
	clear_boss_boulder()

	if boulder_scene == null:
		push_error("BossArena Boulder Scene missing!")
		return

	var boulder = boulder_scene.instantiate()

	if not boulder is RigidBody2D:
		push_error("Boss boulder must use RigidBody2D.")
		boulder.free()
		return

	add_child(boulder)

	boulder.global_position = marker.global_position
	boulder.linear_velocity = Vector2.ZERO
	boulder.angular_velocity = 0.0

	if boulder.has_method("set_launch_state"):
		boulder.set_launch_state("neutral")

	boulder.lifetime = boulder_lifetime

	active_boulder = boulder


# ==========================================
# BOULDER LANDING
# ==========================================

func wait_for_boulder_landing(token: int) -> void:
	var elapsed: float = 0.0

	while elapsed < boulder_landing_timeout:
		if not is_phase_valid(token):
			return

		if not is_instance_valid(active_boulder):
			return

		if elapsed > 0.3:
			if active_boulder.linear_velocity.length() <= (
				boulder_settle_speed
			):
				return

		await get_tree().physics_frame

		elapsed += get_physics_process_delta_time()


# ==========================================
# BOULDER CLEANUP
# ==========================================

func clear_boss_boulder() -> void:
	if is_instance_valid(active_boulder):
		active_boulder.queue_free()

	active_boulder = null


# ==========================================
# END VULNERABILITY
# ==========================================

func end_vulnerability_phase() -> void:
	if not encounter_running:
		return

	phase_token += 1
	var token: int = phase_token

	boss.set_vulnerable(false)
	clear_boss_boulder()

	# Play departure at the vulnerable location.
	await boss.play_animation_and_wait("teleport_leave")

	if not is_phase_valid(token):
		return

	# Hide immediately after departure finishes.
	boss.hide_after_teleport()

	# Recovery occurs while invisible.
	await wait_seconds(recovery_duration)

	if not is_phase_valid(token):
		return

	# Ceiling arrival is handled by the next phase.
	start_attack_phase()


# ==========================================
# SUCCESSFUL HIT
# ==========================================

func _on_vulnerability_ended() -> void:
	if encounter_running:
		end_vulnerability_phase()


# ==========================================
# VICTORY
# ==========================================

func _on_boss_defeated() -> void:
	if not encounter_running:
		return

	encounter_running = false
	phase_token += 1

	clear_projectiles()
	clear_boss_boulder()

	await wait_seconds(victory_delay)

	get_tree().paused = false

	var error: Error = get_tree().change_scene_to_file(
		victory_cutscene_path
	)

	if error != OK:
		push_error(
			"Failed to load victory cutscene: " +
			victory_cutscene_path
		)
