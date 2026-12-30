class_name WebShare
extends Node
# While a room is open, this phone hands the web version to anyone on the same Wi-Fi.
const PORT:=47812; const PAGE:="res://web/play.html.gz"
var srv:=TCPServer.new(); var cl:=[]
static func ready_()->bool: return FileAccess.file_exists(PAGE)
func start()->bool: return ready_() and srv.listen(PORT)==OK
func stop():
	srv.stop()
	for c in cl: c.s.disconnect_from_host()
	cl=[]
func _process(_d):
	while srv.is_connection_available(): var s=srv.take_connection(); s.set_no_delay(true); cl.append({"s":s,"in":"","f":null,"buf":PackedByteArray(),"t":Time.get_ticks_msec()})
	for c in cl.duplicate():
		c.s.poll()
		if c.s.get_status()!=StreamPeerTCP.STATUS_CONNECTED or Time.get_ticks_msec()-c.t>60000: c.s.disconnect_from_host(); cl.erase(c); continue
		if c.f==null and c.buf.is_empty():
			var n=c.s.get_available_bytes()
			if n>0: c["in"]+=c.s.get_data(mini(n,8192))[1].get_string_from_ascii()
			if c["in"].length()>16384: cl.erase(c); c.s.disconnect_from_host(); continue
			if not c["in"].contains("\r\n\r\n"): continue
			var path=c["in"].get_slice(" ",1).get_slice("?",0)
			if c["in"].begins_with("GET ") and path in ["/","/index.html"]:
				c.f=FileAccess.open(PAGE,FileAccess.READ); c.buf=("HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Encoding: gzip\r\nContent-Length: %d\r\nCache-Control: no-cache\r\nConnection: close\r\n\r\n"%c.f.get_length()).to_ascii_buffer()
			else: c.f=false; c.buf="HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_ascii_buffer()
		for k in 6:
			if c.buf.is_empty():
				if c.f is FileAccess and c.f.get_position()<c.f.get_length(): c.buf=c.f.get_buffer(65536)
				else: break
			var r=c.s.put_partial_data(c.buf)
			if r[0]!=OK: c.s.disconnect_from_host(); break
			if r[1]==0: break
			c.t=Time.get_ticks_msec(); c.buf=c.buf.slice(r[1])
		if c.f!=null and c.buf.is_empty() and not (c.f is FileAccess and c.f.get_position()<c.f.get_length()):
			if c.has("bye"):
				if Time.get_ticks_msec()-c.bye>1500: c.s.disconnect_from_host(); cl.erase(c)
			else: c.bye=Time.get_ticks_msec()
