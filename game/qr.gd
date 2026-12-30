class_name QRGen
# Minimal QR encoder (byte mode, error-correction level M, versions 1-6),
# written for the room-join QR shown by the host. No external library.
# Tables: [total codewords, EC codewords per block, block count]
const TBL={1:[26,10,1],2:[44,16,1],3:[70,26,1],4:[100,18,2],5:[134,24,2],6:[172,16,4]}
const ALIGN={1:[],2:[6,18],3:[6,22],4:[6,26],5:[6,30],6:[6,34]}
static var _exp:Array=[]
static var _log:Array=[]
static func _gf():
	if not _exp.is_empty(): return
	_exp.resize(512); _log.resize(256)
	var x=1
	for i in 255:
		_exp[i]=x; _log[x]=i
		x<<=1
		if x&256: x^=0x11d
	for i in range(255,512): _exp[i]=_exp[i-255]
static func _mul(a:int,b:int)->int:
	if a==0 or b==0: return 0
	return _exp[_log[a]+_log[b]]
static func _rs(data:Array,ec:int)->Array:
	# generator polynomial
	var gen=[1]
	for i in ec:
		var ng=[]
		ng.resize(gen.size()+1); ng.fill(0)
		for j in gen.size():
			ng[j]^=_mul(gen[j],_exp[i])
			ng[j+1]^=gen[j]
		gen=ng
	var res=[]
	res.resize(ec); res.fill(0)
	for b in data:
		var f=b^res.pop_front()
		res.append(0)
		if f!=0:
			for j in ec: res[j]^=_mul(gen[ec-1-j],f)
	return res
static func _bits(v:int,n:int,out:Array):
	for i in range(n-1,-1,-1): out.append((v>>i)&1)
static func modules(text:String)->Array:
	_gf()
	var bytes=text.to_utf8_buffer()
	var ver=0; var data_cw=0
	for v in range(1,7):
		var dc=TBL[v][0]-TBL[v][1]*TBL[v][2]
		if bytes.size()<=dc-2: ver=v; data_cw=dc; break
	if ver==0: return []
	var bits:Array=[]
	_bits(0b0100,4,bits); _bits(bytes.size(),8,bits)
	for b in bytes: _bits(b,8,bits)
	var cap=data_cw*8
	for i in mini(4,cap-bits.size()): bits.append(0)
	while bits.size()%8!=0: bits.append(0)
	var pad=[0xec,0x11]; var pi=0
	while bits.size()<cap:
		_bits(pad[pi%2],8,bits); pi+=1
	var data:Array=[]
	for i in range(0,bits.size(),8):
		var v=0
		for j in 8: v=(v<<1)|bits[i+j]
		data.append(v)
	# split into blocks, EC per block, interleave
	var ec=TBL[ver][1]; var nb=TBL[ver][2]; var per=data_cw/nb
	var blocks=[]; var ecs=[]
	for b in nb:
		var blk=data.slice(b*per,(b+1)*per)
		blocks.append(blk); ecs.append(_rs(blk,ec))
	var cw:Array=[]
	for i in per:
		for b in nb: cw.append(blocks[b][i])
	for i in ec:
		for b in nb: cw.append(ecs[b][i])
	var stream:Array=[]
	for c in cw: _bits(c,8,stream)
	for i in 7: stream.append(0) # remainder bits (versions 1-6)
	return _draw(ver,stream)
static func _draw(ver:int,stream:Array)->Array:
	var n=17+4*ver
	var m:Array=[]; var fn:Array=[]
	for y in n:
		var row=[]; var frow=[]
		row.resize(n); row.fill(0); frow.resize(n); frow.fill(false)
		m.append(row); fn.append(frow)
	var setf=func(x,y,v):
		if x>=0 and x<n and y>=0 and y<n: m[y][x]=v; fn[y][x]=true
	# finder patterns + separators
	for c in [[0,0],[n-7,0],[0,n-7]]:
		for dy in range(-1,8):
			for dx in range(-1,8):
				var v=0
				if dx>=0 and dx<7 and dy>=0 and dy<7:
					v=1 if (dx==0 or dx==6 or dy==0 or dy==6 or (dx>=2 and dx<=4 and dy>=2 and dy<=4)) else 0
				setf.call(c[0]+dx,c[1]+dy,v)
	# timing
	for i in range(8,n-8):
		setf.call(i,6,1-(i%2)); setf.call(6,i,1-(i%2))
	# alignment patterns
	var al=ALIGN[ver]
	for cy in al:
		for cx in al:
			if (cx<9 and cy<9) or (cx>n-10 and cy<9) or (cx<9 and cy>n-10): continue
			for dy in range(-2,3):
				for dx in range(-2,3):
					setf.call(cx+dx,cy+dy,1 if maxi(absi(dx),absi(dy))!=1 else 0)
	# dark module + reserve format areas
	setf.call(8,n-8,1)
	for i in 9:
		if not fn[8][i]: setf.call(i,8,0)
		if not fn[i][8]: setf.call(8,i,0)
	for i in 8:
		setf.call(n-1-i,8,0); setf.call(8,n-1-i,0)
	# data placement, mask 2 (column % 3 == 0)
	var idx=0; var x=n-1; var up=true
	while x>0:
		if x==6: x-=1
		for yi in n:
			var y=(n-1-yi) if up else yi
			for dx in [0,-1]:
				var xx=x+dx
				if not fn[y][xx]:
					var bit=stream[idx] if idx<stream.size() else 0
					idx+=1
					if xx%3==0: bit^=1
					m[y][xx]=bit
		x-=2; up=!up
	# format information: EC level M = 00, mask 010
	var fdata=(0<<3)|2
	var rem=fdata<<10
	for i in range(14,9,-1):
		if rem&(1<<i): rem^=0x537<<(i-10)
	var fmt=((fdata<<10)|rem)^0x5412
	var pos1=[[0,8],[1,8],[2,8],[3,8],[4,8],[5,8],[7,8],[8,8],[8,7],[8,5],[8,4],[8,3],[8,2],[8,1],[8,0]]
	for i in 15:
		var bit=(fmt>>i)&1
		m[pos1[i][1]][pos1[i][0]]=(fmt>>(14-i))&1 # this copy runs from the highest bit
		if i<8: m[8][n-1-i]=bit
		else: m[n-15+i][8]=bit
	m[n-8][8]=1
	return m
static func texture(text:String,scale:=8)->ImageTexture:
	var m=modules(text)
	if m.is_empty(): return null
	var n=m.size(); var quiet=4; var dim=(n+quiet*2)*scale
	var img=Image.create(dim,dim,false,Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in n:
		for x in n:
			if m[y][x]==1:
				img.fill_rect(Rect2i((x+quiet)*scale,(y+quiet)*scale,scale,scale),Color.BLACK)
	return ImageTexture.create_from_image(img)
