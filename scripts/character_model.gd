class_name CharacterModels
## Helpers for the Quaternius animated character FBX pack. Characters are
## T-posed and ~4.84 units tall, so they get normalized to a target height
## with their feet at the wrapper origin. The pack's forward axis is +Z,
## while Bayline actors face -Z, hence the 180-degree inner flip.

const PATHS: Array[String] = [
	"res://assets/models/characters/Male_Shirt.fbx",
	"res://assets/models/characters/Male_Casual.fbx",
	"res://assets/models/characters/Male_Suit.fbx",
	"res://assets/models/characters/Female_Casual.fbx",
	"res://assets/models/characters/Female_Dress.fbx",
	"res://assets/models/characters/Female_TankTop.fbx",
]


static func random_path() -> String:
	return PATHS[randi() % PATHS.size()]


static func create(path: String, height := 1.75) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.name = "Character"
	var flip := Node3D.new()
	flip.rotation.y = PI
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	flip.add_child(inst)
	wrapper.add_child(flip)
	var aabb := measure(inst)
	if aabb.size.y > 0.01:
		var s := height / aabb.size.y
		inst.scale = Vector3.ONE * s
		inst.position.y = -aabb.position.y * s
	return wrapper


## Finds the walk / idle / run / punch clips regardless of the Man_/Female_
## prefix and sets sensible loop modes. Returns {} when the model has no
## AnimationPlayer. Shape: {player, walk, idle, run, punch}.
static func find_anims(root: Node) -> Dictionary:
	var ap: AnimationPlayer = root.find_child("AnimationPlayer", true, false)
	if ap == null:
		return {}
	var out := {"player": ap}
	for a in ap.get_animation_list():
		var parts := a.split("|")
		var label := parts[parts.size() - 1].to_lower()
		for key in ["walk", "idle", "run", "punch"]:
			if label.ends_with(key) and not out.has(key):
				out[key] = a
	for key in ["walk", "idle", "run"]:
		if out.has(key):
			ap.get_animation(out[key]).loop_mode = Animation.LOOP_LINEAR
	if out.has("punch"):
		ap.get_animation(out["punch"]).loop_mode = Animation.LOOP_NONE
	return out


## Transform-aware combined AABB of every VisualInstance3D under root,
## expressed in root's local space. Works outside the tree.
static func measure(root: Node3D) -> AABB:
	return _measure_node(root, Transform3D.IDENTITY)


static func _measure_node(n: Node, parent_xf: Transform3D) -> AABB:
	var xf := parent_xf
	if n is Node3D:
		xf = parent_xf * (n as Node3D).transform
	var got := false
	var out := AABB()
	if n is VisualInstance3D:
		out = xf * (n as VisualInstance3D).get_aabb()
		got = out.size.length() > 0.0001
	for c in n.get_children():
		var ca := _measure_node(c, xf)
		if ca.size.length() > 0.0001:
			if not got:
				out = ca
				got = true
			else:
				out = out.merge(ca)
	return out
