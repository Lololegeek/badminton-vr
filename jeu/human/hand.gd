class_name Hand
extends Node3D
# Une main du joueur, manette ou caméra. Ici elle tient une raquette, un volant, ou appuie sur le menu.
static var both: Array[Hand] = []
static var pokes := PackedVector3Array()
var side := 0
var pose := HandPose.new()
var frame := Transform3D.IDENTITY
var scripted := false
var grip_node: XRController3D
var aim_node: XRController3D
var glove: RealHand
var _touch := 0.0

func _init(s: int) -> void:
	side = s

func _ready() -> void:
	both.append(self)
	process_physics_priority = -5
	var tracker := "left_hand" if side == 0 else "right_hand"
	grip_node = _controller(tracker, "grip")
	aim_node = _controller(tracker, "aim")
	glove = RealHand.new(side)
	add_child(glove)

func _exit_tree() -> void:
	both.erase(self)

func _controller(tracker: String, pose_name: String) -> XRController3D:
	var n := XRController3D.new()
	n.tracker = tracker
	n.pose = pose_name
	get_parent().add_child.call_deferred(n)
	return n

func _physics_process(dt: float) -> void:
	_touch -= dt
	if not scripted:
		pose.valid = false
		var o: Node3D = get_parent()
		if not SourceTracking.read(pose, side, o.global_transform):
			SourceController.read(pose, side, grip_node, aim_node)
	visible = pose.valid
	if pose.valid:
		frame = pose.frame
		glove.show_pose(pose)

func pinch_point() -> Vector3:
	return (pose.tip() + pose.thumb()) / 2.0

func rumble(force: float, seconds: float) -> void:
	if not pose.bare and grip_node:
		grip_node.trigger_haptic_pulse("haptic", 0.0, force, seconds, 0.0)

func tap() -> void:
	if _touch <= 0.0:
		_touch = 0.1
		rumble(0.8, 0.06)

static func refresh_pokes() -> void:
	pokes.clear()
	for h in both:
		if h.pose.valid:
			pokes.append(h.pose.tip())
