class_name FragGrenade
extends RigidBody3D
## Süreli patlama, alan hasarı ve fiziksel itki üreten el bombası.

@export var fuse_time: float = 2.4
@export var blast_radius: float = 7.5
@export var max_damage: float = 140.0

var thrower: Node3D = null
var _timer: float = 0.0


func _ready() -> void:
	_timer = fuse_time


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_explode()


func _explode() -> void:
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = blast_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = 1 | 2 | 4
	
	var results := space.intersect_shape(query, 24)
	var damaged_nodes: Dictionary = {}
	for hit in results:
		var collider: Object = hit["collider"]
		if not (collider is Node3D) or damaged_nodes.has(collider):
			continue
		damaged_nodes[collider] = true
		var body := collider as Node3D
		var dist := global_position.distance_to(body.global_position)
		var falloff := clampf(1.0 - (dist / blast_radius), 0.15, 1.0)
		var dmg := max_damage * falloff
		var hc := body.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			hc.take_damage(dmg, thrower)
		elif body is BaseVehicle:
			(body as BaseVehicle).apply_damage(dmg)
		if body is RigidBody3D:
			var push_dir := (body.global_position - global_position).normalized() + Vector3.UP * 0.4
			(body as RigidBody3D).apply_central_impulse(push_dir * 950.0 * falloff)
	
	PoolManager.spawn_impact_spark(global_position, Vector3.UP)
	EventBus.camera_shake_requested.emit(0.32, 0.35)
	EventBus.crime_committed.emit(&"explosion", 22.0, global_position)
	queue_free()
