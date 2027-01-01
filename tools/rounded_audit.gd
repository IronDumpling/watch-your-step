extends SceneTree

# Read only local replay headers, never instantiate serialized objects.
const SPEC = preload("res://scripts/game/tuning.gd").SPEC
const OLD = {"strike_shake":.70,"bump_shake":1.20,"strike_pop":1.30,
	"b_split_skid":.75,"b_trip_skid":.85,"b_back_skid":1.10}
const NEW_KEYS = ["b_local","b_yaw_speed","b_yaw_limit","b_yaw_memory","b_yaw_weight","b_first_grace","bump_replace",
	"hare_start","hare_rate","hare_speed","hare_gap","hare_load","hare_mass","hare_radius","strike_hare","bump_hare","pose_hare",
	"walker_long","bike_long","long_start","long_lane","long_blend","long_pad",
	"hare_scatter","hare_spacing","hare_count","hare_diameter","hare_grains",
	"bird_long","flock_long","air_start","air_pad","bird_cruise","flock_cruise","flock_pitch","flock_cross_pitch","flock_wing",
	"animal_split","dog_cross_pct","hare_cross_pct"]

const PACE_KEYS = ["intro_thin","thin_until","thin_end","protect_balance","protect_fall","protect_tail","flock_retry"]

func rounded(c,version):
	if not c.get("push_on",false) or not c.get("sweeper_on",false):
		return false
	for key in c:
		if key not in SPEC and key not in ["push_on","sweeper_on"]:
			return false
	var changed = false
	for key in SPEC:
		if not c.has(key) and (key in NEW_KEYS or (version=="fall.04" and key in PACE_KEYS)):
			continue
		if not c.has(key) or not (c[key] is float or c[key] is int):
			return false
		if not is_equal_approx(c[key],SPEC[key][1]):
			if key not in OLD or not is_equal_approx(c[key],OLD[key]):
				return false
			changed = true
	return changed

func _initialize():
	var args = OS.get_cmdline_user_args()
	var folder = args[0] if args.size() else "user://runs"
	var total = 0
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".replay"):
			continue
		var f = FileAccess.open(folder.path_join(file),FileAccess.READ)
		if not f or f.get_length()<4:
			continue
		var header = f.get_var(false)
		if header is Dictionary and header.get("version") in ["fall.04","pace.06"] and header.get("cfg") is Dictionary and rounded(header.cfg,header.version):
			print("ROUNDED_ONLY ",header.version," ",file.get_basename())
			total += 1
	print("Rounded headers ",total)
	quit()
