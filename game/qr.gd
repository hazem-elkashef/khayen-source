extends RefCounted
# Minimal QR encoder: byte mode, ECC level L, versions 1 and 2, mask 0.
# No plugins, no internet, no dependencies. Used by the lobby to show a join QR.

var exp_t: Array = []
var log_t: Array = []

func _init() -> void:
	exp_t.resize(512)
	log_t.resize(256)
	for i in 256:
		log_t[i] = 0
	var x := 1
	for i in 255:
		exp_t[i] = x
		log_t[x] = i
		x <<= 1
		if x & 0x100:
			x ^= 0x11D
	for i in 255:
		exp_t[255 + i] = exp_t[i]

func gmul(a: int, b: int) -> int:
	if a == 0 or b == 0:
		return 0
	return exp_t[log_t[a] + log_t[b]]

func rs(data: Array, nsym: int) -> Array:
	var gen: Array = [1]
	for i in nsym:
		var ng: Array = []
		ng.resize(gen.size() + 1)
		for j in ng.size():
			ng[j] = 0
		for j in gen.size():
			ng[j] ^= gen[j]
			ng[j + 1] ^= gmul(gen[j], exp_t[i])
		gen = ng
	var res: Array = []
	res.resize(data.size() + nsym)
	for i in res.size():
		res[i] = 0
	for i in data.size():
		res[i] = data[i]
	for i in data.size():
		var c: int = res[i]
		if c != 0:
			for j in gen.size():
				res[i + j] ^= gmul(gen[j], c)
	return res.slice(data.size())

func version_for(n: int) -> int:
	if n <= 17:
		return 1
	if n <= 32:
		return 2
	return 0

# Returns an Array of rows of 0/1, size 21 or 25, or [] if the text is too long.
func encode(text: String) -> Array:
	var data: Array = Array(text.to_utf8_buffer())
	var ver := version_for(data.size())
	if ver == 0:
		return []
	var size := 17 + 4 * ver
	var nsym := 7 if ver == 1 else 10
	var total := 19 if ver == 1 else 34

	# Bit stream: mode 0100, 8-bit length, data, terminator, pad to byte.
	var bits: Array = []
	for i in 4:
		bits.append(0)
	bits[0] = 0
	bits[1] = 1
	bits[2] = 0
	bits[3] = 0
	for i in 8:
		bits.append((data.size() >> (7 - i)) & 1)
	for b in data:
		for i in 8:
			bits.append((b >> (7 - i)) & 1)
	var cap := total * 8
	var term := mini(4, cap - bits.size())
	for i in term:
		bits.append(0)
	while bits.size() % 8 != 0:
		bits.append(0)
	var cw: Array = []
	var bi := 0
	while bi < bits.size():
		var v := 0
		for j in 8:
			v = (v << 1) | bits[bi + j]
		cw.append(v)
		bi += 8
	var pad := [0xEC, 0x11]
	var k := 0
	while cw.size() < total:
		cw.append(pad[k % 2])
		k += 1
	var ecc := rs(cw, nsym)
	var all: Array = cw + ecc

	# Matrix scaffolding.
	var m: Array = []
	for r in size:
		var row: Array = []
		row.resize(size)
		for c in size:
			row[c] = -1
		m.append(row)
	var fn: Array = []
	for r in size:
		var row: Array = []
		row.resize(size)
		for c in size:
			row[c] = 0
		fn.append(row)

	_place_finder(m, fn, 0, 0)
	_place_finder(m, fn, 0, size - 7)
	_place_finder(m, fn, size - 7, 0)
	for t in range(8, size - 8):
		var v := 1 if t % 2 == 0 else 0
		m[6][t] = v
		fn[6][t] = 1
		m[t][6] = v
		fn[t][6] = 1
	if ver >= 2:
		_place_align(m, fn, size - 9, size - 9)

	# Reserve format areas.
	for f in 9:
		if fn[8][f] == 0:
			fn[8][f] = 1
			m[8][f] = 0
		if fn[f][8] == 0:
			fn[f][8] = 1
			m[f][8] = 0
	for f2 in range(size - 8, size):
		if fn[8][f2] == 0:
			fn[8][f2] = 1
			m[8][f2] = 0
		if fn[f2][8] == 0:
			fn[f2][8] = 1
			m[f2][8] = 0
	m[size - 8][8] = 1
	fn[size - 8][8] = 1

	# Data placement: two-column zigzag from the right, skipping column 6.
	var bit_i := 0
	var total_bits := all.size() * 8
	var col := size - 1
	var upward := true
	while col > 0:
		if col == 6:
			col -= 1
		for step in size:
			var r: int = (size - 1 - step) if upward else step
			for dc in 2:
				var c2: int = col - dc
				if fn[r][c2] == 1:
					continue
				var v := 0
				if bit_i < total_bits:
					v = (all[bit_i >> 3] >> (7 - (bit_i & 7))) & 1
					bit_i += 1
				if (r + c2) % 2 == 0:
					v ^= 1
				m[r][c2] = v
		upward = not upward
		col -= 2

	_place_format(m, fn, 1, 0, size)
	return m

func _place_finder(m: Array, fn: Array, r0: int, c0: int) -> void:
	for r in 7:
		for c in 7:
			var edge: bool = r == 0 or r == 6 or c == 0 or c == 6
			var core: bool = r >= 2 and r <= 4 and c >= 2 and c <= 4
			m[r0 + r][c0 + c] = 1 if (edge or core) else 0
			fn[r0 + r][c0 + c] = 1
	for i in 8:
		var rr: int = r0 - 1 + i
		if rr >= 0 and rr < m.size():
			for cc in [c0 - 1, c0 + 7]:
				if cc >= 0 and cc < m.size() and fn[rr][cc] == 0:
					m[rr][cc] = 0
					fn[rr][cc] = 1
		var cc2: int = c0 - 1 + i
		if cc2 >= 0 and cc2 < m.size():
			for rr2 in [r0 - 1, r0 + 7]:
				if rr2 >= 0 and rr2 < m.size() and fn[rr2][cc2] == 0:
					m[rr2][cc2] = 0
					fn[rr2][cc2] = 1

func _place_align(m: Array, fn: Array, r0: int, c0: int) -> void:
	for r in 5:
		for c in 5:
			var edge: bool = r == 0 or r == 4 or c == 0 or c == 4
			var core: bool = r == 2 and c == 2
			m[r0 + r][c0 + c] = 1 if (edge or core) else 0
			fn[r0 + r][c0 + c] = 1

func _place_format(m: Array, fn: Array, ecc_bits: int, mask: int, size: int) -> void:
	var data := (ecc_bits << 3) | mask
	var rem := data << 10
	var g := 0x537
	while _bitlen(rem) - _bitlen(g) >= 0:
		rem ^= g << (_bitlen(rem) - _bitlen(g))
	var bits := ((data << 10) | rem) ^ 0x5412
	# First copy: column 8 down, then row 8 across the top-left finder.
	for i in range(0, 6):
		_set_fn(m, fn, i, 8, (bits >> i) & 1)
	_set_fn(m, fn, 7, 8, (bits >> 6) & 1)
	_set_fn(m, fn, 8, 8, (bits >> 7) & 1)
	_set_fn(m, fn, 8, 7, (bits >> 8) & 1)
	for i in range(9, 15):
		_set_fn(m, fn, 8, 14 - i, (bits >> i) & 1)
	# Second copy: split between bottom-left and top-right.
	for i in range(0, 8):
		_set_fn(m, fn, size - 1 - i, 8, (bits >> i) & 1)
	for i in range(8, 15):
		_set_fn(m, fn, 8, size - 15 + i, (bits >> i) & 1)
	_set_fn(m, fn, size - 8, 8, 1)

func _bitlen(x: int) -> int:
	var n := 0
	var v: int = x
	while v != 0:
		n += 1
		v >>= 1
	return n

func _set_fn(m: Array, fn: Array, r: int, c: int, v: int) -> void:
	if r < 0 or c < 0 or r >= m.size() or c >= m.size():
		return
	m[r][c] = v
	fn[r][c] = 1
