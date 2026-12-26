"""Exercise the actual tag workflow publisher against a stateful offline gh."""

from __future__ import annotations

import hashlib
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NAMES = ("release-bom.json", "release-bom.sha256", "install.sh", "install.sh.sha256")
COMMIT = "a" * 40
MOCK = r"""#!/usr/bin/env python3
import json,os,shutil,sys
from pathlib import Path
from urllib.parse import urlsplit,parse_qs
r=Path(os.environ['MOCK_ROOT']); args=sys.argv[1:]; mode=os.environ['MOCK_MODE']
with (r/'calls.jsonl').open('a') as f:f.write(json.dumps(args)+'\n')
p=r/'state.json'; s=json.loads(p.read_text()) if p.exists() else {}
def save():p.write_text(json.dumps(s))
def document():
 assets=list(s['assets'])
 if mode=='missing':assets=assets[:-1]
 if mode=='extra':assets=assets+[{'id':999,'name':'extra.txt','size':1,'state':'uploaded'}]
 if mode=='bad-size':assets=[{**a,'size':a['size']+1} for a in assets]
 if mode=='not-uploaded':assets=[{**a,'state':'new'} for a in assets]
 if mode=='changed-assets' and s['reads']>1:assets=[{**a,'id':a['id']+10} for a in assets]
 result={'id':99 if mode=='replaced-release' and s['reads']>1 else s['id'],'tag_name':'v1.2.3','draft':s['draft'],'prerelease':False,'immutable':s['published'],'assets':assets}
 if mode=='premature-public':result.update(draft=False,immutable=True)
 if mode=='wrong-release-tag':result['tag_name']='v9.9.9'
 if mode=='prerelease':result['prerelease']=True
 if mode=='not-immutable' and s['published']:result['immutable']=False
 return result
if args[:2]==['release','create']:
 # Baseline workflow reproduction: the original combined command publishes.
 s={'draft':'--draft' in args,'published':'--draft' not in args,'id':17,'reads':0,'downloads':0,'assets':[]};save();sys.exit(0)
assert args[0]=='api',args
endpoint=args[1]
method=args[args.index('--method')+1] if '--method' in args else 'GET'
if '/git/ref/tags/' in endpoint:
 print(json.dumps({'ref':'refs/tags/v1.2.3','object':{'type':'commit' if mode=='lightweight' else 'tag','sha':('d' if mode=='changed-tag' and s.get('reads',0)>1 else 'b')*40}}));sys.exit(0)
if '/git/tags/' in endpoint:
 print(json.dumps({'tag':'v1.2.3','object':{'type':'commit','sha':('c' if mode=='wrong-tag' else 'a')*40}}));sys.exit(0)
if endpoint.endswith('/releases') and method=='POST':
 assert 'draft=true' in args and 'prerelease=false' in args
 s={'draft':True,'published':False,'id':17,'reads':0,'downloads':0,'assets':[]};save()
 (r/'uploaded').mkdir();print(json.dumps(document()));sys.exit(0)
if endpoint.startswith('https://uploads.github.com/'):
 assert method=='POST' and '/releases/17/assets?' in endpoint
 if mode=='upload-failure':sys.exit(1)
 name=parse_qs(urlsplit(endpoint).query)['name'][0]
 source=Path(args[args.index('--input')+1]);shutil.copyfile(source,r/'uploaded'/name)
 row={'id':100+len(s['assets']),'name':name,'size':source.stat().st_size,'state':'uploaded','updated_at':'2026-01-01T00:00:00Z'}
 s['assets'].append(row);save();print(json.dumps(row));sys.exit(0)
if '/releases/assets/' in endpoint:
 assert method=='GET' and 'Accept: application/octet-stream' in args
 s['downloads']+=1;save()
 if mode=='download-failure':sys.exit(1)
 row=next(a for a in s['assets'] if str(a['id'])==endpoint.rsplit('/',1)[1])
 data=(r/'uploaded'/row['name']).read_bytes()
 if mode=='corrupt' and row['name']=='install.sh':data=bytes([data[0]^1])+data[1:]
 sys.stdout.buffer.write(data);sys.exit(0)
assert endpoint.endswith('/releases/17'),endpoint
if method=='PATCH':
 assert 'draft=false' in args
 assert s['draft'] and s['downloads']==4 and s['reads']>=2
 s['draft']=False;s['published']=True;save()
else:s['reads']+=1;save()
print(json.dumps(document()))
"""


class PublicationTests(unittest.TestCase):
    def run_publisher(self, mode="success", corrupt_local=False):
        temporary = tempfile.TemporaryDirectory(prefix="base-demo-publication-test-")
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        assets = root / "base-demo-release-assets"
        assets.mkdir()
        (assets / "release-bom.json").write_text(
            json.dumps(
                {
                    "release": {
                        "repository": "basefoundry/base-demo",
                        "tag": "v1.2.3",
                        "version": "1.2.3",
                        "commit": COMMIT,
                    }
                }
            )
        )
        (assets / "install.sh").write_text('#!/bin/bash\nprintf "fixture\\n"\n')
        for name, sidecar in (
            ("release-bom.json", "release-bom.sha256"),
            ("install.sh", "install.sh.sha256"),
        ):
            digest = hashlib.sha256((assets / name).read_bytes()).hexdigest()
            (assets / sidecar).write_text(f"{digest}  {name}\n")
        if corrupt_local:
            (assets / "install.sh.sha256").write_text("0" * 64 + "  install.sh\n")
        (root / "CHANGELOG.md").write_text(
            "## [1.2.3] - 2026-01-01\n\nFixture notes.\n"
        )
        (root / "bin").mkdir()
        (root / "bin/gh").write_text(MOCK)
        (root / "bin/gh").chmod(0o755)
        # The real workflow's final run block is the system under test.
        source = (ROOT / ".github/workflows/release.yml").read_text()
        # The publisher is the final literal run block. Extract only that shell
        # text, failing on any new YAML step rather than parsing YAML ourselves.
        block = source.rsplit("        run: |\n", 1)[1]
        self.assertTrue(
            all(
                not line.strip() or line.startswith("          ")
                for line in block.splitlines()
            )
        )
        block = (
            "\n".join(line[10:] if line.strip() else "" for line in block.splitlines())
            + "\n"
        )
        script = root / "publisher.sh"
        script.write_text(block)
        env = {
            **os.environ,
            "PATH": str(root / "bin") + os.pathsep + os.environ["PATH"],
            "RUNNER_TEMP": str(root),
            "GITHUB_WORKSPACE": str(ROOT),
            "GITHUB_REF_NAME": "v1.2.3",
            "GITHUB_REPOSITORY": "basefoundry/base-demo",
            "GITHUB_SHA": COMMIT,
            "MOCK_ROOT": str(root),
            "MOCK_MODE": mode,
            "PYTHONDONTWRITEBYTECODE": "1",
        }
        result = subprocess.run(
            ["bash", "-e", str(script)],
            cwd=root,
            env=env,
            capture_output=True,
            check=False,
            text=True,
            timeout=15,
        )
        state = (
            json.loads((root / "state.json").read_text())
            if (root / "state.json").exists()
            else {}
        )
        calls = (
            [
                json.loads(line)
                for line in (root / "calls.jsonl").read_text().splitlines()
            ]
            if (root / "calls.jsonl").exists()
            else []
        )
        return result, state, calls

    def test_uploaded_bytes_are_checked_before_explicit_publication(self):
        result, state, calls = self.run_publisher()
        self.assertEqual(result.returncode, 0, result.stderr)
        create = next(
            i
            for i, c in enumerate(calls)
            if c[0] == "api" and c[1].endswith("/releases")
        )
        self.assertIn("draft=true", calls[create])
        download = next(i for i, c in enumerate(calls) if "/releases/assets/" in c[1])
        publish = next(i for i, c in enumerate(calls) if "PATCH" in c)
        self.assertLess(create, download)
        self.assertLess(download, publish)
        self.assertFalse(
            any("/releases/tags/" in c[1] or c[1] == "graphql" for c in calls)
        )
        self.assertTrue(state["published"])
        self.assertFalse(state["draft"])
        self.assertIn("uploaded draft assets verified", result.stdout)

    def test_bad_uploaded_bytes_or_identity_leave_draft_unpublished(self):
        for mode in (
            "changed-tag",
            "upload-failure",
            "download-failure",
            "corrupt",
            "missing",
            "extra",
            "bad-size",
            "not-uploaded",
            "changed-assets",
            "replaced-release",
            "premature-public",
            "wrong-release-tag",
            "prerelease",
        ):
            with self.subTest(mode=mode):
                result, state, calls = self.run_publisher(mode)
                self.assertNotEqual(result.returncode, 0, result.stdout)
                self.assertTrue(state.get("draft"), result.stderr)
                self.assertFalse(state["published"])
                self.assertFalse(any("PATCH" in call for call in calls))

    def test_bad_remote_tag_prevents_draft_creation(self):
        for mode in ("lightweight", "wrong-tag"):
            with self.subTest(mode=mode):
                result, state, calls = self.run_publisher(mode)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(state, {})
                self.assertFalse(
                    any("POST" in call or "PATCH" in call for call in calls)
                )

    def test_invalid_local_sidecar_prevents_draft_creation(self):
        result, state, calls = self.run_publisher(corrupt_local=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(state, {})
        self.assertEqual(calls, [])

    def test_nonimmutable_publication_is_reported_as_failure(self):
        result, state, calls = self.run_publisher("not-immutable")
        self.assertNotEqual(result.returncode, 0)
        self.assertTrue(state["published"])
        self.assertIn("immutable", result.stderr)
        self.assertFalse(any(call[:2] == ["release", "delete"] for call in calls))


if __name__ == "__main__":
    unittest.main()
