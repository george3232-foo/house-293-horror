"""Lossless static-host packaging for the Godot room and exterior streams."""
from pathlib import Path
import argparse, gzip, hashlib, json

root = Path(__file__).resolve().parent.parent
web = root / 'docs'
manifest = web / 'scene.json'
size = 12 * 1024 * 1024


def digest(data):
    return hashlib.sha256(data).hexdigest()


def pack(data):
    assets = web / 'assets'
    assets.mkdir(exist_ok=True)
    textures = json.loads((data / 'inside.json').read_text())['mat']
    referenced = {p for maps in textures.values() for p in maps if p}
    files, bundle, content = [], [], bytearray()

    def flush():
        if not content:
            return
        raw = gzip.compress(content, compresslevel=6, mtime=0)
        key = digest(raw)[:22]+'.bin'
        (assets/key).write_bytes(raw)
        files.append(dict(url='assets/'+key, bytes=len(raw), pieces=bundle.copy()))
        content.clear()
        bundle.clear()

    for p in sorted(data.iterdir()):
        if p.suffix not in ('.dat','.bin','.json'):
            continue
        if p.name.startswith('m') and p.suffix=='.dat' and p.stem not in referenced:
            continue
        n = p.stat().st_size
        if len(content)+n > size:
            flush()
        with p.open('rb') as src:
            while part := src.read(size):
                bundle.append(dict(name=p.name, length=n, offset=src.tell()-len(part), bytes=len(part)))
                content.extend(part)
                if n>size:
                    flush()
    flush()
    if manifest.exists():
        prior=json.loads(manifest.read_text())['groups']
        for record in prior:
            if record['url'] not in {f['url'] for f in files}:
                p=web / record['url']
                if p.parent==assets and p.suffix=='.bin':p.unlink(missing_ok=True)
    total=sum(f['bytes'] for f in files)
    manifest.write_text(json.dumps(dict(total=total,groups=files),separators=(',',':'))+'\n')
    print(len(files),'bundles,',total,'compressed bytes')


def unpack(data):
    data.mkdir(exist_ok=True,parents=True)
    for group in json.loads(manifest.read_text())['groups']:
        path=web/group['url']
        raw=path.read_bytes()
        assert digest(raw)[:22]==path.stem
        block=memoryview(gzip.decompress(raw))
        for piece in group['pieces']:
            p=data/piece['name']
            assert p.parent==data and not p.is_symlink()
            with p.open('ab' if piece['offset'] else 'wb') as dst:
                assert dst.tell()==piece['offset']
                dst.write(block[:piece['bytes']])
            block=block[piece['bytes']:]
        assert not block
    print('Restored',data)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode',choices=('pack','unpack'))
    parser.add_argument('directory',type=Path,nargs='?',default=root/'game'/'data')
    args=parser.parse_args()
    (pack if args.mode=='pack' else unpack)(args.directory)
