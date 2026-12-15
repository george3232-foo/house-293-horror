#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
engine=${GODOT:-godot4}
"$engine" --headless --path game --import
"$engine" --headless --path game --export-release Web
cp build/house.js build/house.wasm build/house.*worklet.js docs/
python3 - <<'PY'
import gzip,hashlib,json
from pathlib import Path
raw=Path('build/house.pck').read_bytes()
blob=gzip.compress(raw,compresslevel=6,mtime=0)
Path('docs/game.bin').write_bytes(blob)
info={'revision':hashlib.sha256(blob).hexdigest()[:12],'game':len(blob),'wasm':Path('docs/house.wasm').stat().st_size}
Path('docs/engine.json').write_text(json.dumps(info)+'\n')
print('Runtime',info)
PY
