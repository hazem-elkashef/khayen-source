extends SceneTree
# Measurement harness for the LAN path. Runs the real main scene headlessly.
#   NT=host NTCOUNT=8  godot --headless --path . --script res://nettest.gd
#   NT=join NTCODE=XXXXX godot --headless --path . --script res://nettest.gd
# Host prints CODE=..., starts the match once a client is in, then prints stats.

var m
var role := ""
var phase := "wait"
var t := 0.0
var start_snap := 0
var start_mv := 0
var secs := 0

func _initialize():
	role = OS.get_environment("NT")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	create_timer(1.0).timeout.connect(_start)

func _start():
	if role == "host":
		m.cfg["count"] = float(OS.get_environment("NTCOUNT") if OS.get_environment("NTCOUNT") != "" else "8")
		m.cfg["bots"] = 1.0
		m.host()
		print("CODE=", m.net.my_code())
		phase = "waiting"
		create_timer(40.0).timeout.connect(func(): _report("HOST")); 
	elif role == "join":
		var code = OS.get_environment("NTCODE")
		m.multiplayer.connection_failed.connect(func(): print("EV connection_failed"))
		m.multiplayer.connected_to_server.connect(func(): print("EV connected"))
		m.multiplayer.server_disconnected.connect(func(): print("EV server_disconnected"))
		print("DECODED=", m.net.ip_from_code(code))
		m.join_code(code)
		phase = "joined"
		create_timer(14.0).timeout.connect(func(): _report("CLIENT"))
	else:
		print("usage"); quit()

func _process(d):
	t += d
	if role == "host" and phase == "waiting" and m.lob.size() >= 2:
		phase = "starting"; create_timer(1.5).timeout.connect(_go)
	return false

func _go():
	m.start_match()
	phase = "running"
	start_snap = m.net.snap_n
	start_mv = m.net.mv_n
	print("MATCH started players=%d bots=%s" % [m.P.size(), str(m.cfg["bots"])])
	create_timer(12.0).timeout.connect(func(): _report("HOST"))

func _report(who):
	var n = m.P.size()
	var snap_rate = (m.net.snap_n - start_snap) / 10.0
	var mv_rate = (m.net.mv_n - start_mv) / 10.0
	var bytes = (int(m.net.snap_bytes) if m.net.get("snap_bytes") != null else n * 16)
	print("%s mode=%s players=%d snap/s=%.1f mv/s=%.1f bytes/snap=%d ping min/avg/max=%d/%d/%d fps=%s" % [
		who, m.mode, n, snap_rate, mv_rate, bytes,
		(0 if m.net.ping_min == 999999 else m.net.ping_min),
		(0 if m.net.ping_cnt == 0 else int(m.net.ping_sum / m.net.ping_cnt)),
		m.net.ping_max, str(m.fps[3])])
	quit()
