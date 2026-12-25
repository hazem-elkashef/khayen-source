extends RefCounted
# Reads the URL that launched the app (khayen://join?code=XXXXX) and returns the room code.
# Safe when the plugin is not in the build: every call returns "" instead of failing.

static func launch_url() -> String:
	if not Engine.has_singleton("Deeplink"):
		return ""
	var dl := Engine.get_singleton("Deeplink")
	if dl == null or not dl.has_method("getLaunchUrl"):
		return ""
	var u: String = str(dl.getLaunchUrl())
	return u

static func launch_code() -> String:
	var u := launch_url()
	if not u.begins_with("khayen://join"):
		return ""
	var i := u.find("code=")
	if i < 0:
		return ""
	var c := u.substr(i + 5).strip_edges()
	var amp := c.find("&")
	if amp >= 0:
		c = c.substr(0, amp)
	return c.strip_edges()

static func clear() -> void:
	if Engine.has_singleton("Deeplink"):
		var dl := Engine.get_singleton("Deeplink")
		if dl != null and dl.has_method("clearLaunchUrl"):
			dl.clearLaunchUrl()
