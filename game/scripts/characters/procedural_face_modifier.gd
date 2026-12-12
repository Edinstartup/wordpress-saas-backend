class_name ProceduralFaceModifier
extends SkeletonModifier3D
## Runs after the AnimationTree each frame: procedural head tracking,
## blinking (eyelid bones) and jaw flapping while talking.

var look_target: Vector3 = Vector3.INF
var look_weight: float = 0.0
var talk_time: float = 0.0
var head_bone: int = -1
var lid_l: int = -1
var lid_r: int = -1
var jaw_bone: int = -1
var _blink_t: float = 2.0
var _blink_phase: float = -1.0
var _head_rot: Quaternion = Quaternion.IDENTITY


func bind(skel: Skeleton3D) -> void:
	head_bone = skel.find_bone("head")
	lid_l = skel.find_bone("lid.L")
	lid_r = skel.find_bone("lid.R")
	jaw_bone = skel.find_bone("jaw")


func _process_modification_with_delta(delta: float) -> void:
	var skel: Skeleton3D = get_skeleton()
	if skel == null:
		return
	# Blink.
	_blink_t -= delta
	if _blink_t <= 0.0 and _blink_phase < 0.0:
		_blink_phase = 0.0
	var lid_scale: float = 1.0
	if _blink_phase >= 0.0:
		_blink_phase += delta / 0.14
		lid_scale = 1.0 + 6.0 * sin(clampf(_blink_phase, 0.0, 1.0) * PI)
		if _blink_phase >= 1.0:
			_blink_phase = -1.0
			_blink_t = randf_range(2.0, 5.5)
	for b: int in [lid_l, lid_r]:
		if b >= 0:
			var s: Vector3 = skel.get_bone_pose_scale(b)
			skel.set_bone_pose_scale(b, Vector3(s.x, s.y * lid_scale, s.z))
	# Jaw flap while talking.
	if jaw_bone >= 0 and talk_time > 0.0:
		talk_time -= delta
		var open: float = absf(sin(Time.get_ticks_msec() / 1000.0 * 17.0)) * 0.35
		var r: Quaternion = skel.get_bone_pose_rotation(jaw_bone)
		skel.set_bone_pose_rotation(jaw_bone, r * Quaternion(Vector3.RIGHT, open))
	# Head look (clamped, smoothed).
	if head_bone < 0:
		return
	var want := Quaternion.IDENTITY
	if look_target != Vector3.INF and look_weight > 0.01:
		var head_global: Transform3D = skel.global_transform * skel.get_bone_global_pose(head_bone)
		var local_dir: Vector3 = (head_global.basis.inverse() * (look_target - head_global.origin)).normalized()
		var yaw: float = clampf(atan2(local_dir.x, local_dir.z), -1.0, 1.0)
		var pitch: float = clampf(-asin(clampf(local_dir.y, -1.0, 1.0)), -0.5, 0.4)
		want = Quaternion(Vector3.UP, yaw * look_weight) * Quaternion(Vector3.RIGHT, pitch * look_weight)
	_head_rot = _head_rot.slerp(want, 1.0 - exp(-8.0 * delta))
	var pose: Quaternion = skel.get_bone_pose_rotation(head_bone)
	skel.set_bone_pose_rotation(head_bone, pose * _head_rot)
