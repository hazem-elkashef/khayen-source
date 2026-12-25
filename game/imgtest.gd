extends SceneTree
func _initialize():
	var t0 = Time.get_ticks_msec()
	var img = Image.new()
	var err = img.load("res://assets/map0.png")
	print("load err=", err, " size=", img.get_width(), "x", img.get_height(), " in ", Time.get_ticks_msec()-t0, "ms")
	var tex = ImageTexture.create_from_image(img)
	print("texture=", tex, " ")
	quit()
