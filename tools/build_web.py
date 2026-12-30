#!/usr/bin/env python3
"""Assemble a single-file web page from a Godot 4.4 web export.

    python3 tools/build_web.py <export-dir> <wrapper.html> <out.html>

<export-dir> is what `godot --headless --export-release "Web"` produced:
index.html, index.js, index.wasm, index.pck (plus worklet and icons).

<wrapper.html> is the loader shell the page is built on. It must carry the
placeholder the original single-file page used:

    <script id="khayen-pck-gz" type="text/plain"></script>

and a GODOT_CONFIG whose fileSizes mention "index.pck".

The script fills that shell so the result is one self-contained file:
  * index.pck  -> gzipped, base64, inside #khayen-pck-gz, and exposed to the
                  loader as a blob URL in GODOT_CONFIG.mainPack
  * index.wasm -> base64 data URI, substituted for every "index.wasm" literal
  * index.js, index.audio.worklet.js -> inlined as <script> bodies

Anything the wrapper does not reference is left alone. If the pck placeholder
is missing the script stops with a clear error instead of writing a page that
would silently fail to load its data.
"""

import base64
import gzip
import re
import sys
from pathlib import Path

PCK_ANCHOR = re.compile(
    r'(<script[^>]*id="khayen-pck-gz"[^>]*>)(.*?)(</script>)', re.S
)


def read_text(path):
    return path.read_text(encoding="utf-8")


def inline_script(doc, name, body, tag):
    """Replace <script src="name"></script> with an inline body."""
    pattern = re.compile(
        r'<script[^>]*src="' + re.escape(name) + r'"[^>]*>\s*</script>', re.S
    )
    if not pattern.search(doc):
        return doc, False
    return pattern.sub(lambda _m: tag.format(body=body), doc, count=1), True


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    export_dir = Path(sys.argv[1])
    wrapper_path = Path(sys.argv[2])
    out_path = Path(sys.argv[3])

    pck_path = export_dir / "index.pck"
    wasm_path = export_dir / "index.wasm"
    js_path = export_dir / "index.js"
    for needed in (pck_path, wasm_path, js_path, wrapper_path):
        if not needed.is_file():
            sys.exit(f"build_web: missing {needed}")

    doc = read_text(wrapper_path)

    # 1. the pack: gzipped and base64ed into the page
    pck_gz = gzip.compress(pck_path.read_bytes(), compresslevel=9, mtime=0)
    pck_b64 = base64.b64encode(pck_gz).decode("ascii")
    if not PCK_ANCHOR.search(doc):
        sys.exit(
            'build_web: the wrapper has no <script id="khayen-pck-gz"> '
            "placeholder, so the pack cannot be embedded. This wrapper is not "
            "the one the single-file page was built with."
        )
    doc = PCK_ANCHOR.sub(
        lambda m: m.group(1) + pck_b64 + m.group(3), doc, count=1
    )

    # the loader reads the pack from a blob URL built off that base64
    bootstrap = (
        "<script>(function(){"
        'var el=document.getElementById("khayen-pck-gz");'
        "if(!el||!el.textContent.trim())return;"
        'var raw=atob(el.textContent.trim());'
        "var bytes=new Uint8Array(raw.length);"
        "for(var i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i);"
        "var url=URL.createObjectURL(new Blob([bytes],"
        '{type:"application/octet-stream"}));'
        'if(typeof GODOT_CONFIG!=="undefined")GODOT_CONFIG.mainPack=url;'
        "})();</script>"
    )
    if "</head>" in doc:
        doc = doc.replace("</head>", bootstrap + "</head>", 1)
    else:
        doc = bootstrap + doc

    # 2. the engine script and its worklet, inlined
    doc, js_inlined = inline_script(
        doc, "index.js", read_text(js_path), "<script>{body}</script>"
    )
    worklet = export_dir / "index.audio.worklet.js"
    if worklet.is_file():
        doc, _ = inline_script(
            doc,
            "index.audio.worklet.js",
            read_text(worklet),
            "<script>{body}</script>",
        )

    # 3. the wasm, as a data URI the loader can fetch
    wasm_b64 = base64.b64encode(wasm_path.read_bytes()).decode("ascii")
    wasm_uri = "data:application/wasm;base64," + wasm_b64
    doc, wasm_hits = re.subn(r'"index\.wasm"', '"%s"' % wasm_uri, doc)

    # keep the declared pack size consistent with what is embedded
    doc = re.sub(
        r'"index\.pck"\s*:\s*\d+', '"index.pck":%d' % len(pck_gz), doc
    )

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(doc, encoding="utf-8")

    print(
        "build_web: wrote %s (%.1f MB); pck %.1f MB -> gz %.1f MB; "
        "js inlined=%s; wasm refs=%d"
        % (
            out_path,
            out_path.stat().st_size / 1e6,
            pck_path.stat().st_size / 1e6,
            len(pck_gz) / 1e6,
            js_inlined,
            wasm_hits,
        )
    )
    if not js_inlined:
        print(
            "build_web: warning: the wrapper does not load index.js by src; "
            "the page may not boot",
            file=sys.stderr,
        )
    if wasm_hits == 0:
        print(
            "build_web: warning: no \"index.wasm\" reference found to replace; "
            "the page will ask for a file that is not there",
            file=sys.stderr,
        )


if __name__ == "__main__":
    main()
