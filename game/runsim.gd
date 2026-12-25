extends SceneTree
func _initialize(): var t=load("res://test.gd").new(); root.add_child(t); t.sims.call_deferred()
