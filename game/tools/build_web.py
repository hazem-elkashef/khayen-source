"""Puts a freshly exported index.pck inside the single-file web wrapper.
usage: python build_web.py <wrapper.html> <index.pck> <out.html> [<out.html.gz for the phone to serve>]"""
import sys,gzip,base64,re
src,pck,out=sys.argv[1:4]; s=open(src,encoding='utf-8').read(); d=open(pck,'rb').read(); z=gzip.compress(d,9,mtime=0)
a=s.index('<script id="khayen-pck-gz" type="text/plain">')+len('<script id="khayen-pck-gz" type="text/plain">'); b=s.index('</script>',a)
s=s[:a]+base64.b64encode(z).decode()+s[b:]
s,n=re.subn(r"('index\.pck':\{id:'khayen-pck-gz',type:'application/octet-stream',size:)\d+(,gz:)\d+",lambda m:f"{m[1]}{len(d)}{m[2]}{len(z)}",s); assert n==1
s,n=re.subn(r'("index\.pck":)\d+',lambda m:f"{m[1]}{len(d)}",s); assert n==1
# the page also has to run when a friend's phone serves it over plain http on the Wi-Fi
k="\t\tif (!Features.isSecureContext()) {\n\t\t\tmissing.push('Secure Context - Check web server configuration (use HTTPS)');\n\t\t}\n"
if k in s: s=s.replace(k,'')
for a,b in (("(location.protocol==='file:'?Promise.resolve():ctx.audioWorklet","((location.protocol==='file:'||!ctx.audioWorklet)?Promise.resolve():ctx.audioWorklet"),("if(location.protocol==='file:'){if(start","if(location.protocol==='file:'||!GodotAudio.ctx.audioWorklet){if(start")):
    assert a in s or b in s,a; s=s.replace(a,b)
open(out,'w',encoding='utf-8').write(s); print('html MB',round(len(s)/1e6,1))
if len(sys.argv)>4: g=gzip.compress(s.encode(),6,mtime=0); open(sys.argv[4],'wb').write(g); print('gz MB',round(len(g)/1e6,1))
