extends SceneTree
func _initialize():
	print("file build.gradle: ", FileAccess.file_exists("res://android/build/build.gradle"))
	print("dir res://android: ", DirAccess.dir_exists_absolute("res://android"))
	print("dir res://android/build: ", DirAccess.dir_exists_absolute("res://android/build"))
	print("config.gradle: ", FileAccess.file_exists("res://android/build/config.gradle"))
	print("gradlew: ", FileAccess.file_exists("res://android/build/gradlew"))
	quit()
