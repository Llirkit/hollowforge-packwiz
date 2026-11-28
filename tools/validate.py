"""Check the published pack's hashes and bounded contents without installing mods."""
import hashlib
import pathlib
import tomllib

root=pathlib.Path(__file__).resolve().parents[1]
pack=tomllib.loads((root/'pack.toml').read_text(encoding='utf-8'))
assert pack['versions']=={'minecraft':'1.21.1','neoforge':'21.1.267'}
index_path=root/pack['index']['file']
assert hashlib.new(pack['index']['hash-format'],index_path.read_bytes()).hexdigest()==pack['index']['hash']
index=tomllib.loads(index_path.read_text(encoding='utf-8'))
files=index.get('files',[])
assert files,'The pack is empty'
for item in files:
    path=pathlib.PurePosixPath(item['file'])
    assert not path.is_absolute() and '..' not in path.parts
    assert path.parts[0]=='mods' and str(path).endswith('.pw.toml'),path
    assert b'\r\n' not in (root/path).read_bytes(),f'{path}: use LF so Git preserves the indexed bytes'
    assert hashlib.new(item.get('hash-format',index['hash-format']),(root/path).read_bytes()).hexdigest()==item['hash'],path
    mod=tomllib.loads((root/path).read_text(encoding='utf-8'))
    assert mod['side'] in ('client','server','both')
    assert 'automodpack' not in mod['filename'].lower()
    assert mod['download']['url'].startswith('https://cdn.modrinth.com/data/')
    assert mod['download']['hash-format']=='sha512' and len(mod['download']['hash'])==128
print(f'Validated {len(files)} mod metadata files, index and pack hashes')
