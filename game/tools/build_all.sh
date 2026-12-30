#!/bin/bash
# web first, because the APK carries a copy of the web page for friends on the same Wi-Fi
set -e; cd /home/claude/v2/game; G=/home/claude/tools/godot; O=/home/claude/out2
$G --headless --path . --import >/dev/null 2>&1 || true
xvfb-run -a $G --headless --path . --export-release Web ../web/index.html >/tmp/web.log 2>&1
python3 tools/build_web.py ../web/wrapper.html ../web/index.pck $O/Khayen-web-single.html web/play.html.gz
xvfb-run -a $G --headless --path . --export-release Android $O/raw20.apk >/tmp/apk.log 2>&1
cd $O; java -jar ../dl/signer.jar -a raw20.apk --ks /home/claude/keys/test.keystore --ksAlias test --ksPass android --ksKeyPass android -o signed --allowResign | grep -E "verified|SHA256"; cp signed/raw20-aligned-signed.apk Khayen.apk; ls -la Khayen.apk Khayen-web-single.html
