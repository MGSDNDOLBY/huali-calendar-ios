#!/usr/bin/env python3
"""Push HuaLi source to GitHub, run macOS Actions build, download unsigned IPA."""
import base64
import hashlib
import io
import json
import os
import pathlib
import sys
import time
import urllib.error
import urllib.request
import zipfile

ROOT = pathlib.Path(r"D:/WorkBuddy/ChineseCalendar")
OUT = ROOT / "build-out"
AUTH_FILE = pathlib.Path(r"D:/WorkBuddy/PiliPlus-Guest/.auth/token")
STATE = OUT / "state.json"
TOKEN = AUTH_FILE.read_text(encoding="utf-8").strip()
REPO_NAME = "huali-calendar-ios"
WORKFLOW = "build.yml"
API = "https://api.github.com"

SKIP_DIRS = {".git", "build", "build-out", ".build", "DerivedData", "__pycache__"}
SKIP_FILES = {".DS_Store"}

state = json.loads(STATE.read_text(encoding="utf-8")) if STATE.exists() else {}


def save_state():
    OUT.mkdir(parents=True, exist_ok=True)
    STATE.write_text(json.dumps(state, indent=2), encoding="utf-8")


def log(*a):
    print(*a, flush=True)


def redact(s):
    return s.replace(TOKEN, "***")


class NoAuthOnRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        new = super().redirect_request(req, fp, code, msg, headers, newurl)
        if new is not None and "api.github.com" not in new.full_url:
            new.headers.pop("Authorization", None)
            new.unredirected_hdrs.pop("Authorization", None)
        return new


opener = urllib.request.build_opener(NoAuthOnRedirect())


def api(method, path, body=None, raw=False, timeout=90):
    url = path if path.startswith("http") else API + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(
        url,
        data=data,
        method=method,
        headers={
            "Accept": "application/vnd.github+json",
            "Authorization": "Bearer " + TOKEN,
            "User-Agent": "WorkBuddy-HuaLi",
            "X-GitHub-Api-Version": "2022-11-28",
            **({"Content-Type": "application/json"} if data else {}),
        },
    )
    try:
        with opener.open(req, timeout=timeout) as r:
            payload = r.read()
            if raw:
                return payload, dict(r.headers), r.status
            return (json.loads(payload) if payload else {}), dict(r.headers), r.status
    except urllib.error.HTTPError as e:
        payload = e.read()
        if raw:
            return payload, dict(e.headers), e.code
        try:
            return json.loads(payload), dict(e.headers), e.code
        except Exception:
            return {"status": e.code, "body": payload[:400].decode(errors="replace")}, dict(e.headers), e.code


def blob_sha(data: bytes) -> str:
    h = hashlib.sha1()
    h.update(b"blob %d\0" % len(data))
    h.update(data)
    return h.hexdigest()


def local_files():
    out = {}
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for f in filenames:
            if f in SKIP_FILES:
                continue
            p = pathlib.Path(dirpath) / f
            rel = p.relative_to(ROOT).as_posix()
            out[rel] = p.read_bytes()
    return out


me, _, _ = api("GET", "/user")
if "login" not in me:
    log("FATAL: cannot resolve GitHub user:", me)
    sys.exit(1)
owner = me["login"]
full = f"{owner}/{REPO_NAME}"
log("GitHub user:", owner)

repo, _, code = api("GET", f"/repos/{full}")
if code != 200:
    repo, _, code = api(
        "POST",
        "/user/repos",
        {
            "name": REPO_NAME,
            "description": "HuaLi - Chinese lunar calendar iOS app (Awe Liquid Glass inspired)",
            "private": False,
            "has_issues": False,
            "has_projects": False,
            "has_wiki": False,
        },
    )
    if repo.get("full_name") != full:
        log("FATAL: create repo failed:", repo)
        sys.exit(1)
    log("Created repo:", repo["html_url"])
    time.sleep(3)
else:
    log("Using repo:", repo["html_url"])

local = local_files()
log("Local files:", len(local))

remote_tree = {}
parent_sha = None
ref, _, rcode = api("GET", f"/repos/{full}/git/ref/heads/main")
if rcode != 200:
    log("Repo empty (ref status %s), seeding initial commit..." % rcode)
    seed = base64.b64encode(b"# HuaLi\n\nChinese lunar calendar iOS app.\n").decode()
    api("PUT", f"/repos/{full}/contents/README.md", {"message": "init", "content": seed})
    time.sleep(3)
    ref, _, rcode = api("GET", f"/repos/{full}/git/ref/heads/main")
if rcode == 200 and ref.get("object", {}).get("sha"):
    parent_sha = ref["object"]["sha"]
    commit, _, _ = api("GET", f"/repos/{full}/git/commits/{parent_sha}")
    tree_sha = commit.get("tree", {}).get("sha")
    if tree_sha:
        t, _, _ = api("GET", f"/repos/{full}/git/trees/{tree_sha}?recursive=1")
        for e in t.get("tree", []):
            if e.get("type") == "blob":
                remote_tree[e["path"]] = e["sha"]
        log("Remote files:", len(remote_tree))

entries = []
uploaded = 0
for rel, data in sorted(local.items()):
    sha = blob_sha(data)
    if remote_tree.get(rel) != sha:
        b, _, bc = api(
            "POST",
            f"/repos/{full}/git/blobs",
            {"content": base64.b64encode(data).decode("ascii"), "encoding": "base64"},
        )
        if "sha" not in b:
            log("FATAL: blob upload failed for", rel, b)
            sys.exit(1)
        sha = b["sha"]
        uploaded += 1
    mode = "100755" if rel.endswith(".sh") else "100644"
    entries.append({"path": rel, "mode": mode, "type": "blob", "sha": sha})
log("Uploaded blobs:", uploaded, "unchanged:", len(entries) - uploaded)

removed = sorted(set(remote_tree) - set(local))
if removed:
    log("Removed upstream files:", removed[:10], "..." if len(removed) > 10 else "")

if uploaded == 0 and not removed and state.get("sha"):
    log("No file changes; reusing last commit", state["sha"])
else:
    tree, _, tc = api("POST", f"/repos/{full}/git/trees", {"tree": entries})
    if "sha" not in tree:
        log("FATAL: create tree failed:", tree)
        sys.exit(1)
    msg = "HuaLi: Chinese lunar calendar iOS app"
    commit, _, cc = api(
        "POST",
        f"/repos/{full}/git/commits",
        {"message": msg, "tree": tree["sha"], "parents": [parent_sha] if parent_sha else []},
    )
    if "sha" not in commit:
        log("FATAL: create commit failed:", commit)
        sys.exit(1)
    new_sha = commit["sha"]
    if parent_sha:
        r, _, rc = api("PATCH", f"/repos/{full}/git/refs/heads/main", {"sha": new_sha, "force": True})
    else:
        r, _, rc = api("POST", f"/repos/{full}/git/refs", {"ref": "refs/heads/main", "sha": new_sha})
    if rc not in (200, 201):
        log("FATAL: update ref failed:", r)
        sys.exit(1)
    state["sha"] = new_sha
    state.pop("run_id", None)
    seq = state.get("seq", 0) + 1
    state["seq"] = seq
    save_state()
    log("Pushed commit:", new_sha[:10], "seq", seq)

sha = state["sha"]

run_id = state.get("run_id")
if not run_id:
    runs = []
    for i in range(24):
        r, _, _ = api("GET", f"/repos/{full}/actions/runs?per_page=20")
        runs = [x for x in r.get("workflow_runs", []) if x.get("head_sha") == sha]
        if runs:
            break
        if i == 6:
            log("No run yet, dispatching workflow...")
            api("POST", f"/repos/{full}/actions/workflows/{WORKFLOW}/dispatches", {"ref": "main"})
        time.sleep(5)
    if not runs:
        log("FATAL: no workflow run found for", sha[:10])
        sys.exit(1)
    run_id = runs[0]["id"]
    state["run_id"] = run_id
    state["run_url"] = runs[0]["html_url"]
    save_state()
    log("Run:", state["run_url"])
else:
    log("Resuming run:", state.get("run_url"))


def show_jobs():
    j, _, _ = api("GET", f"/repos/{full}/actions/runs/{run_id}/jobs")
    for job in j.get("jobs", []):
        log(f"  job {job.get('name')}: {job.get('status')} {job.get('conclusion')}")
        for s in job.get("steps", []):
            log(f"    - {s.get('name')}: {s.get('status')} {s.get('conclusion')}")


def dump_logs():
    blob, _, code = api("GET", f"/repos/{full}/actions/runs/{run_id}/logs", raw=True, timeout=180)
    if code != 200 or not blob:
        log("cannot fetch logs, status", code)
        return
    if blob[:2] == b"PK":
        z = zipfile.ZipFile(io.BytesIO(blob))
        txt = "\n".join(z.read(n).decode(errors="replace") for n in z.namelist())
    else:
        txt = blob.decode("utf-8-sig", errors="replace")
    txt = redact(txt)
    hits = [l for l in txt.splitlines() if "error:" in l or "##[error]" in l or "fatal:" in l or "FAILED" in l]
    log("=== error lines ===")
    for l in hits[:100]:
        log(l[:600])
    log("=== tail ===")
    log(txt[-7000:])


start = time.time()
last = ""
while True:
    r, _, _ = api("GET", f"/repos/{full}/actions/runs/{run_id}")
    status, conclusion = r.get("status"), r.get("conclusion")
    msg = f"status={status} conclusion={conclusion} elapsed={int(time.time()-start)}s"
    if msg != last:
        log(msg)
        last = msg
        if status != "completed":
            show_jobs()
    if status == "completed":
        if conclusion != "success":
            log("BUILD FAILED")
            show_jobs()
            dump_logs()
            sys.exit(2)
        break
    if time.time() - start > 3600:
        log("TIMEOUT")
        sys.exit(3)
    time.sleep(15)

log("Build succeeded")

r, _, _ = api("GET", f"/repos/{full}/actions/runs/{run_id}/artifacts?per_page=50")
arts = r.get("artifacts", [])
log("Artifacts:", [(a.get("name"), a.get("size_in_bytes", a.get("size"))) for a in arts])
art = next((a for a in arts if a["name"] == "HuaLi-unsigned-ipa"), None)
if not art:
    log("FATAL: artifact missing")
    sys.exit(1)
blob, _, code = api("GET", art["archive_download_url"], raw=True, timeout=600)
if code != 200 or blob[:2] != b"PK":
    log("FATAL: artifact download failed", code, blob[:120])
    sys.exit(1)
z = zipfile.ZipFile(io.BytesIO(blob))
names = z.namelist()
ipa_name = next((n for n in names if n.lower().endswith(".ipa")), None)
if not ipa_name:
    log("FATAL: no ipa inside artifact zip:", names[:20])
    sys.exit(1)
OUT.mkdir(parents=True, exist_ok=True)
out = OUT / "HuaLi-unsigned.ipa"
out.write_bytes(z.read(ipa_name))
state["ipa"] = str(out)
state["ipa_size"] = out.stat().st_size
save_state()
log("IPA READY:", out, out.stat().st_size, "bytes")
