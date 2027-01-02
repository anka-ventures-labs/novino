"""Pin place packages in a game, fetch their store.py packs, mount read-only under res://places/<id>/.

    python3 place.py take PLACE_REPO COMMIT [--branch BRANCH] [--store STORE] [--mirror WHERE] [--cache DIR] [--offline] [--engine ENGINE]
    python3 place.py check [ID...] [--engine ENGINE]
    python3 place.py drop ID
    python3 place.py list

PLACE_REPO is a Git clone of a place package holding place.package.json (format 1), CREDITS.md,
its text data in Git, and optional store.json packs for heavy built binaries. Files always come
from the commit, never from the place repository's working tree.

A game mounts each place read-only (files 0444/0555, directories 0755 so Godot can write local
.import/.uid sidecars into res://places/<id>/ and cache into .godot/imported/) and records the
commit, every file's SHA-256 and the required Atum World commit in places.lock.json. Taking the
same commit again does nothing when nothing changed. Any failure or interruption leaves the old
mounted place and places.lock.json whole.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import lzma
import tempfile
from pathlib import Path, PurePosixPath

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import engine  # noqa: E402
import store  # noqa: E402

MANIFEST = "place.package.json"
LOCK_NAME = "places.lock.json"
LOCK_VERSION = 1
MANIFEST_FORMAT = 1
ID_RE = re.compile(r"^[a-z0-9][a-z0-9_-]{0,63}$")
FORBIDDEN_SUFFIXES = (".import", ".uid", ".pyc")
FORBIDDEN_NAMES = (".DS_Store", "Icon\r")
FORBIDDEN_PARTS = (".git", "__pycache__")


class PlaceError(Exception):
    pass


def _safe_rel(path, label="path"):
    """Validate a clean relative POSIX path with no traversal, links, or .git."""
    if not isinstance(path, str):
        raise PlaceError(f"Invalid {label}: {path!r}")
    try:
        clean = store.plain(path)
    except store.Trouble as err:
        raise PlaceError(str(err)) from err
    parts = PurePosixPath(clean).parts
    if any(p in FORBIDDEN_PARTS for p in parts):
        raise PlaceError(f"Refused {label}: {clean!r}")
    return clean


def _check_package_file(path):
    clean = _safe_rel(path, "package file")
    p = PurePosixPath(clean)
    if p.name in FORBIDDEN_NAMES or p.suffix in FORBIDDEN_SUFFIXES:
        raise PlaceError(f"Refused generated file {clean!r} in place package")
    return clean


def _no_symlinks_to(root, rel_path):
    """Ensure no component along `root / rel_path` is a symlink or has a file where a dir is needed."""
    cur = root
    parts = PurePosixPath(rel_path).parts if rel_path != "." else ()
    for i, part in enumerate(parts):
        cur = cur / part
        if cur.is_symlink():
            raise PlaceError(f"{cur.relative_to(root)} is a link. Places hold plain files only.")
        if i < len(parts) - 1 and cur.exists() and not cur.is_dir():
            raise PlaceError(f"{cur.relative_to(root)} is not a directory")
    return cur


def _rmtree_ro(path):
    """Remove a directory tree that may contain read-only files or folders."""
    path = Path(path)
    if not path.exists() and not path.is_symlink():
        return
    if path.is_symlink() or path.is_file():
        if os.name == "nt":
            os.chmod(path, 0o644)
        path.unlink()
        return
    os.chmod(path, 0o755)
    for item in sorted(path.rglob("*")):
        if item.is_symlink():
            continue
        if item.is_dir():
            os.chmod(item, 0o755)
        elif os.name == "nt":
            os.chmod(item, 0o644)
    shutil.rmtree(path)


def _read_atum_lock(root):
    lock_file = root / "atum.lock.json"
    if lock_file.is_symlink():
        raise PlaceError("atum.lock.json is a link.")
    if not lock_file.is_file():
        raise PlaceError(f"No atum.lock.json in {root}. Pin Atum World with engine.py first.")
    try:
        data = json.loads(lock_file.read_text())
    except ValueError as err:
        raise PlaceError("atum.lock.json is not valid JSON.") from err
    if data.get("version") != 2 or not engine.SHA_RE.fullmatch(str(data.get("commit", ""))):
        raise PlaceError("atum.lock.json is not a pin this tool can read.")
    return data


def _read_lock(root, new=False):
    lock_file = root / LOCK_NAME
    if lock_file.is_symlink():
        raise PlaceError(f"{LOCK_NAME} is a link.")
    if not lock_file.exists():
        if new:
            return None
        raise PlaceError(f"No {LOCK_NAME} in {root}.")
    try:
        data = json.loads(lock_file.read_text())
    except ValueError as err:
        raise PlaceError(f"{LOCK_NAME} is not valid JSON.") from err
    if not isinstance(data, dict) or data.get("version") != LOCK_VERSION or not isinstance(data.get("places"), dict):
        raise PlaceError(f"{LOCK_NAME} is not a lock file this tool can read.")
    project = data.get("project", "game")
    if project != ".":
        _safe_rel(project, "project")
    for place_id, entry in data["places"].items():
        if not ID_RE.fullmatch(place_id) or not isinstance(entry, dict) or entry.get("mount") != _mount_rel(project, place_id):
            raise PlaceError(f"{place_id}: invalid mount in {LOCK_NAME}")
    return data


def write_lock(lock_file, data):
    """Write places.lock.json atomically via store.publish."""
    payload = json.dumps(data, indent=1, ensure_ascii=False, sort_keys=True) + "\n"
    store.publish(lock_file, lambda at: at.write_text(payload))


def _default_project(root, explicit):
    if explicit is not None:
        return "." if explicit == "." else _safe_rel(explicit, "project")
    if (root / "game" / "project.godot").is_file():
        return "game"
    if (root / "project.godot").is_file():
        return "."
    return "game"


def _mount_rel(project, place_id):
    return f"places/{place_id}" if project == "." else f"{project}/places/{place_id}"


def _overlaps(a, b):
    return a == b or (a + "/").startswith(b + "/") or (b + "/").startswith(a + "/")


def _check_engine(need, have, engine_repo, place_id, verified=None):
    if have == need:
        return have
    if engine_repo:
        try:
            ok = engine.check_ancestor(engine_repo, need, have)
        except engine.Pin as err:
            raise PlaceError(str(err)) from err
        if not ok:
            raise PlaceError(
                f"Place {place_id!r} needs Atum World {need[:7]} or newer, and this game pins {have[:7]}"
            )
        return have
    if verified is not None and have == verified:
        return verified
    raise PlaceError(
        f"Place {place_id!r} needs Atum World {need[:7]}, and this game pins {have[:7]}. "
        "Pass --engine ENGINE to verify ancestry, or update Atum World"
    )


def _read_manifest(git, commit):
    try:
        rows = engine.read_tree(git, commit, MANIFEST)
    except engine.Pin as err:
        raise PlaceError(f"{commit[:7]} has no {MANIFEST}: {err}") from err
    if len(rows) != 1 or rows[0][0] != MANIFEST:
        raise PlaceError(f"{MANIFEST} must be a single file at the repository root")
    try:
        said = json.loads(rows[0][2].decode("utf-8"))
    except (UnicodeDecodeError, ValueError) as err:
        raise PlaceError(f"{MANIFEST} is not valid JSON") from err
    if not isinstance(said, dict):
        raise PlaceError(f"{MANIFEST} must be a JSON object")
    fmt = said.get("format")
    if type(fmt) is not int or fmt != MANIFEST_FORMAT:
        raise PlaceError(f"{MANIFEST}: unsupported format {fmt!r} (expected {MANIFEST_FORMAT})")
    place_id = said.get("id")
    if not isinstance(place_id, str) or not ID_RE.fullmatch(place_id):
        raise PlaceError(f"{MANIFEST}: invalid place id {place_id!r}")
    eng = said.get("engine")
    if not isinstance(eng, str) or not engine.SHA_RE.fullmatch(eng):
        raise PlaceError(f"{MANIFEST}: 'engine' must be a full 40-hex Atum World commit")
    credits_path = _check_package_file(said.get("credits"))
    holds_raw = said.get("holds")
    if not isinstance(holds_raw, list) or not all(isinstance(h, str) for h in holds_raw):
        raise PlaceError(f"{MANIFEST}: 'holds' must be a list of paths")
    holds = [_safe_rel(h, "holds entry") for h in holds_raw]
    for i, a in enumerate(holds):
        for b in holds[i + 1:]:
            if _overlaps(a, b):
                raise PlaceError(f"{MANIFEST}: holds entries {a!r} and {b!r} overlap")
    store_path = said.get("store")
    if store_path is not None:
        store_path = _check_package_file(store_path)
    if not holds and not store_path:
        raise PlaceError(f"{MANIFEST}: place must hold at least one path in 'holds' or a 'store' list")
    return {
        "format": fmt,
        "id": place_id,
        "holds": holds,
        "engine": eng,
        "credits": credits_path,
        "store": store_path,
        "raw": rows[0][2],
        "mode": rows[0][1],
    }


def _repo_origin(repo):
    done = subprocess.run(["git", "-C", str(repo), "remote", "get-url", "origin"], capture_output=True, text=True)
    return engine.normalize_repo(done.stdout) if done.returncode == 0 and done.stdout.strip() else ""


def _verify_entry(root, place_id, entry, atum_commit, engine_repo=None):
    mount_rel = _safe_rel(entry.get("mount"), "mount")
    if not engine.SHA_RE.fullmatch(str(entry.get("commit", ""))):
        raise PlaceError(f"{place_id}: invalid commit in {LOCK_NAME}")
    if not engine.SHA_RE.fullmatch(str(entry.get("engine", ""))):
        raise PlaceError(f"{place_id}: invalid engine commit in {LOCK_NAME}")
    _check_engine(entry["engine"], atum_commit, engine_repo, place_id, verified=entry.get("engine_verified"))
    mount = _no_symlinks_to(root, mount_rel)
    if not mount.is_dir():
        raise PlaceError(f"{place_id}: mount folder {mount_rel} is missing")
    files_meta = entry.get("files")
    if not isinstance(files_meta, dict) or not files_meta:
        raise PlaceError(f"{place_id}: lock lists no files")
    expected = {}
    for rel, rec in files_meta.items():
        _check_package_file(rel)
        if not isinstance(rec, dict) or not re.fullmatch(r"[0-9a-f]{64}", str(rec.get("sha256", ""))):
            raise PlaceError(f"{place_id}: invalid file entry {rel!r} in {LOCK_NAME}")
        expected[rel] = rec["sha256"]
    try:
        actual = engine.scan_files(mount, ["."], sidecar_for=set(expected))
    except engine.Pin as err:
        raise PlaceError(f"{place_id}: {err}") from err
    changed, missing, extra = engine.diff_files(expected, actual)
    if changed or missing or extra:
        parts = []
        if changed:
            parts.append("changed: " + ", ".join(changed[:8]) + (" ..." if len(changed) > 8 else ""))
        if missing:
            parts.append("missing: " + ", ".join(missing[:8]) + (" ..." if len(missing) > 8 else ""))
        if extra:
            parts.append("extra: " + ", ".join(extra[:8]) + (" ..." if len(extra) > 8 else ""))
        raise PlaceError(f"{place_id} ({mount_rel}): " + "; ".join(parts))
    return mount_rel, len(expected)


def _reusable_pack_files(name, pack, prefix, old_mount, old_entry):
    """Return {full_rel: (old_path, sha256)} if an already-verified mounted pack matches `pack` byte-for-byte."""
    if not old_mount or not old_entry:
        return None
    old_pack = (old_entry.get("packs") or {}).get(name)
    if not isinstance(old_pack, dict):
        return None
    if (
        old_pack.get("file") != pack["file"]
        or old_pack.get("sha256") != pack["sha256"]
        or old_pack.get("contents") != pack["contents"]
    ):
        return None
    old_files = old_entry.get("files") or {}
    matched = {}
    sums = {}
    total_size = 0
    for full_rel, rec in old_files.items():
        if prefix and not full_rel.startswith(prefix):
            continue
        rel = full_rel[len(prefix):]
        if store.left(rel, pack["leave"]):
            continue
        if not any(rel == top or rel.startswith(top + "/") for top in pack["holds"]):
            continue
        src = old_mount / full_rel
        if src.is_symlink() or not src.is_file():
            return None
        total_size += src.stat().st_size
        matched[full_rel] = (src, rec["sha256"])
        sums[rel] = rec["sha256"]
    if len(matched) != pack["files"] or total_size != pack["size"]:
        return None
    if store.together(sums) != pack["contents"]:
        return None
    return matched


def _fetch_store_packs(
    git, commit, store_rel, store_where, work_dir,
    *, mirror=None, cache=None, offline=None, old_mount=None, old_entry=None,
):
    """Read store.json from commit, fetch/verify changed packs via store.py, and reuse unchanged ones.
    Returns (pack_records, {rel_path: (action, src_path, sha256)}) where action is 'move' or 'link'."""
    try:
        rows = engine.read_tree(git, commit, store_rel)
    except engine.Pin as err:
        raise PlaceError(f"{commit[:7]} has no {store_rel}: {err}") from err
    if len(rows) != 1 or rows[0][0] != store_rel:
        raise PlaceError(f"{store_rel} must be a single file")
    book_file = work_dir / "store.json"
    book_file.write_bytes(rows[0][2])
    try:
        said = store.read(book_file)
    except store.Trouble as err:
        raise PlaceError(f"{store_rel}: {err}") from err
    packs = said.get("packs", {})
    if not packs:
        return {}, {}
    where = store_where or os.environ.get("ATUM_STORE") or said.get("store")
    eff_mirror = mirror if mirror is not None else os.environ.get("ATUM_STORE_MIRROR")
    eff_cache = cache if cache is not None else os.environ.get("ATUM_STORE_CACHE")
    eff_offline = (os.environ.get("ATUM_OFFLINE") == "1") if offline is None else bool(offline)
    prefix = PurePosixPath(store_rel).parent.as_posix()
    prefix = "" if prefix == "." else prefix + "/"
    records = {}
    extracted = {}
    for idx, name in enumerate(sorted(packs)):
        pack = packs[name]
        reused = _reusable_pack_files(name, pack, prefix, old_mount, old_entry)
        if reused is not None:
            for full_rel, (src_path, sha) in reused.items():
                _check_package_file(full_rel)
                if full_rel in extracted:
                    raise PlaceError(f"pack {name}: duplicate path {full_rel!r}")
                extracted[full_rel] = ("link", src_path, sha)
            records[name] = {
                "file": pack["file"],
                "sha256": pack["sha256"],
                "contents": pack["contents"],
            }
            continue
        if not where and not eff_mirror and not eff_cache and not eff_offline:
            raise PlaceError("Which store? Name it with --store, --mirror, or in ATUM_STORE (or pass --offline for local cache)")
        pack_work = work_dir / f"pack-{idx}"
        pack_work.mkdir()
        packed = pack_work / "archive.tar.xz"
        try:
            store.bring(pack, where, packed, mirror=mirror, cache=cache, offline=offline)
            came, sums = store.unpack(pack, packed, pack_work)
        except (store.Trouble, OSError, tarfile.TarError, lzma.LZMAError) as err:
            raise PlaceError(f"pack {name}: {err}") from err
        finally:
            if packed.exists():
                packed.unlink()
        for rel, tmp_path in came.items():
            full_rel = _check_package_file(prefix + rel)
            if full_rel in extracted:
                raise PlaceError(f"pack {name}: duplicate path {full_rel!r}")
            extracted[full_rel] = ("move", tmp_path, sums[rel])
        records[name] = {
            "file": pack["file"],
            "sha256": pack["sha256"],
            "contents": pack["contents"],
        }
    return records, extracted


def _preserve_sidecars(old_mount, old_entry, staging, files_lock):
    """Copy Godot .import/.uid sidecars for files whose path and SHA-256 did not change."""
    if not old_mount or not old_mount.is_dir() or not old_entry:
        return
    old_files = old_entry.get("files") or {}
    for rel, rec in files_lock.items():
        old_rec = old_files.get(rel)
        if not isinstance(old_rec, dict) or old_rec.get("sha256") != rec["sha256"]:
            continue
        for suf in (".import", ".uid"):
            src = old_mount / (rel + suf)
            if src.is_file() and not src.is_symlink():
                dest = staging / (rel + suf)
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(src, dest)
                os.chmod(dest, 0o644)


def take(
    root, place_repo, commit,
    *, branch=None, store_where=None, mirror=None, cache=None, offline=None, engine_repo=None, project=None,
):
    root = Path(root).resolve()
    atum = _read_atum_lock(root)
    atum_commit = atum["commit"]
    old_lock = _read_lock(root, new=True)
    proj = _default_project(root, project if project is not None else (old_lock.get("project") if old_lock else None))
    if old_lock and old_lock.get("project", "game") != proj:
        raise PlaceError(f"{LOCK_NAME} already uses project {old_lock.get('project')!r}, not {proj!r}")

    # Peek at origin for repository matching once we know the place id.
    try:
        git = engine.reader(place_repo, commit, branch=branch, repository=None)
    except engine.Pin as err:
        raise PlaceError(str(err)) from err

    manifest = _read_manifest(git, commit)
    place_id = manifest["id"]
    old_entry = old_lock["places"].get(place_id) if old_lock else None
    repo_url = _repo_origin(place_repo)
    if old_entry and old_entry.get("repository"):
        try:
            git = engine.reader(place_repo, commit, branch=branch, repository=old_entry["repository"])
        except engine.Pin as err:
            raise PlaceError(str(err)) from err
        repo_url = old_entry["repository"]

    verified_engine = _check_engine(
        manifest["engine"], atum_commit, engine_repo, place_id,
        verified=old_entry.get("engine_verified") if old_entry and old_entry["engine"] == manifest["engine"] else None,
    )

    mount_rel = _mount_rel(proj, place_id)
    for tree_dest in atum.get("trees", {}).values():
        if _overlaps(mount_rel, tree_dest):
            raise PlaceError(f"{mount_rel} overlaps engine folder {tree_dest}")
    if old_lock:
        for other_id, other in old_lock["places"].items():
            if other_id != place_id and _overlaps(mount_rel, other["mount"]):
                raise PlaceError(f"{mount_rel} overlaps place {other_id!r} at {other['mount']}")

    mount = _no_symlinks_to(root, mount_rel)
    if old_entry is None:
        if mount.exists():
            raise PlaceError(f"{mount_rel} already exists and is not managed by {LOCK_NAME}")
    elif mount.exists():
        # Refuse overwriting local edits inside an existing mounted place.
        _verify_entry(root, place_id, old_entry, atum_commit, engine_repo=engine_repo)
        # Idempotent fast path: same commit, same engine verification, clean mount -> do nothing.
        if (
            old_entry["commit"] == commit
            and old_entry["mount"] == mount_rel
            and old_entry["engine"] == manifest["engine"]
            and old_entry.get("engine_verified") == verified_engine
            and old_entry.get("repository", "") == repo_url
        ):
            print(f"{place_id} {commit[:7]}: already up to date ({len(old_entry['files'])} files)")
            return old_entry, False

    # Collect Git files from commit (never working tree).
    git_files = {MANIFEST: (manifest["mode"], manifest["raw"])}
    try:
        credit_rows = engine.read_tree(git, commit, manifest["credits"])
    except engine.Pin as err:
        raise PlaceError(f"{commit[:7]} has no credits file {manifest['credits']}: {err}") from err
    if len(credit_rows) != 1 or credit_rows[0][0] != manifest["credits"] or not credit_rows[0][2].strip():
        raise PlaceError(f"Credits file {manifest['credits']} must be a non-empty file")
    git_files[manifest["credits"]] = (credit_rows[0][1], credit_rows[0][2])

    for item in manifest["holds"]:
        try:
            rows = engine.read_tree(git, commit, item)
        except engine.Pin as err:
            raise PlaceError(str(err)) from err
        for name, mode, data in rows:
            clean = _check_package_file(name)
            git_files[clean] = (mode, data)

    # Ensure mount parent exists (no symlinks) so staging is on the same filesystem.
    mount.parent.mkdir(parents=True, exist_ok=True)
    _no_symlinks_to(root, PurePosixPath(mount_rel).parent.as_posix())

    staging = Path(tempfile.mkdtemp(prefix=f".staging-{place_id}-", dir=mount.parent))
    backup = None
    moved_in = False
    verified_mount = mount if (old_entry is not None and mount.is_dir()) else None
    try:
        pack_records = {}
        pack_files = {}
        with tempfile.TemporaryDirectory(prefix=f".placework-{place_id}-", dir=mount.parent) as work_tmp:
            work_dir = Path(work_tmp)
            if manifest["store"]:
                pack_records, pack_files = _fetch_store_packs(
                    git, commit, manifest["store"], store_where, work_dir,
                    mirror=mirror, cache=cache, offline=offline,
                    old_mount=verified_mount, old_entry=old_entry,
                )
                overlap = set(git_files) & set(pack_files)
                if overlap:
                    first = sorted(overlap)[0]
                    raise PlaceError(f"{first!r} appears in both Git and a store pack")

            all_names = sorted(set(git_files) | set(pack_files))
            try:
                store.apart(all_names)
            except store.Trouble as err:
                raise PlaceError(str(err)) from err

            files_lock = {}
            for rel, (mode, data) in sorted(git_files.items()):
                dest = staging / rel
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
                os.chmod(dest, 0o555 if mode == "100755" else 0o444)
                files_lock[rel] = {"sha256": engine.digest(data), "mode": mode}

            for rel, (action, src_path, sha) in sorted(pack_files.items()):
                dest = staging / rel
                dest.parent.mkdir(parents=True, exist_ok=True)
                if action == "link":
                    try:
                        os.link(src_path, dest)
                    except OSError:
                        shutil.copyfile(src_path, dest)
                    os.chmod(dest, 0o444)
                else:
                    try:
                        os.replace(src_path, dest)
                    except OSError:
                        shutil.copyfile(src_path, dest)
                    os.chmod(dest, 0o444)
                files_lock[rel] = {"sha256": sha, "mode": "100644"}

            _preserve_sidecars(verified_mount, old_entry, staging, files_lock)

        # Ensure every directory inside staging is 0755 (writable for Godot .import/.uid sidecars).
        os.chmod(staging, 0o755)
        for d in staging.rglob("*"):
            if d.is_dir():
                os.chmod(d, 0o755)

        new_entry = {
            "repository": repo_url,
            "commit": commit,
            "format": manifest["format"],
            "mount": mount_rel,
            "engine": manifest["engine"],
            "engine_verified": verified_engine,
            "credits": manifest["credits"],
            "packs": pack_records,
            "files": files_lock,
        }
        new_places = dict(old_lock["places"]) if old_lock else {}
        new_places[place_id] = new_entry
        new_lock = {"version": LOCK_VERSION, "project": proj, "places": new_places}

        if mount.exists():
            backup = mount.parent / f".backup-{place_id}-{os.getpid()}-{id(staging):x}"
            os.rename(mount, backup)
        os.rename(staging, mount)
        moved_in = True
        write_lock(root / LOCK_NAME, new_lock)
    except BaseException:
        if moved_in and mount.exists():
            try:
                os.rename(mount, staging)
            except OSError:
                _rmtree_ro(mount)
        if backup is not None and backup.exists() and not mount.exists():
            os.rename(backup, mount)
        raise
    finally:
        if staging.exists():
            _rmtree_ro(staging)
    if backup is not None and backup.exists():
        _rmtree_ro(backup)

    print(f"{place_id} {commit[:7]}: mounted {len(new_entry['files'])} files at {mount_rel}")
    return new_entry, True


def check(root, ids=None, *, engine_repo=None):
    root = Path(root).resolve()
    atum = _read_atum_lock(root)
    lock = _read_lock(root)
    places = lock["places"]
    wanted = list(ids) if ids else sorted(places)
    missing_ids = [i for i in wanted if i not in places]
    if missing_ids:
        raise PlaceError(f"{LOCK_NAME} has no place {', '.join(repr(i) for i in missing_ids)}")
    errors = []
    for place_id in wanted:
        try:
            mount_rel, count = _verify_entry(root, place_id, places[place_id], atum["commit"], engine_repo=engine_repo)
            print(f"{place_id} {places[place_id]['commit'][:7]}: ok ({count} files at {mount_rel})")
        except PlaceError as err:
            errors.append(str(err))
    if errors:
        raise PlaceError("\n".join(errors))
    return len(wanted)


def drop(root, place_id, *, engine_repo=None):
    root = Path(root).resolve()
    atum = _read_atum_lock(root)
    lock = _read_lock(root)
    if place_id not in lock["places"]:
        raise PlaceError(f"{LOCK_NAME} has no place {place_id!r}")
    entry = lock["places"][place_id]
    mount = _no_symlinks_to(root, _safe_rel(entry["mount"], "mount"))
    if mount.exists():
        _verify_entry(root, place_id, entry, atum["commit"], engine_repo=engine_repo)
    new_places = {k: v for k, v in lock["places"].items() if k != place_id}
    write_lock(root / LOCK_NAME, {"version": LOCK_VERSION, "project": lock.get("project", "game"), "places": new_places})
    if mount.exists():
        _rmtree_ro(mount)
    print(f"{place_id}: dropped")


def list_places(root):
    root = Path(root).resolve()
    lock = _read_lock(root)
    for place_id in sorted(lock["places"]):
        entry = lock["places"][place_id]
        print(
            f"{place_id}  {entry['commit'][:7]}  {entry['mount']}  "
            f"{len(entry['files'])} files  engine>={entry['engine'][:7]}"
        )
    return lock["places"]


def main(words):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_take = sub.add_parser("take", help="Mount or update a place package at a commit")
    p_take.add_argument("repo", type=Path, help="Git clone of the place package")
    p_take.add_argument("commit", help="Full 40-hex commit SHA")
    p_take.add_argument("--branch", help="Require commit to be on origin/BRANCH")
    p_take.add_argument("--store", help="store.py folder or https:// URL (else ATUM_STORE or store.json)")
    p_take.add_argument("--mirror", help="store.py mirror folder or https:// URL checked before --store")
    p_take.add_argument("--cache", help="local pack cache folder (else ATUM_STORE_CACHE or ~/.cache/atum/store)")
    p_take.add_argument("--offline", action="store_true", default=None, help="forbid network downloads; reuse mounted packs, cache, or local mirror/store")
    p_take.add_argument("--engine", type=Path, help="Atum World clone to check minimum engine ancestry")
    p_take.add_argument("--root", type=Path, default=Path("."), help="Game root holding atum.lock.json")
    p_take.add_argument("--project", help="Godot project folder relative to --root (default: game or .)")

    p_check = sub.add_parser("check", help="Verify mounted places against places.lock.json")
    p_check.add_argument("ids", nargs="*", help="Place IDs to check (default: all)")
    p_check.add_argument("--engine", type=Path, help="Atum World clone to verify updated atum.lock.json")
    p_check.add_argument("--root", type=Path, default=Path("."), help="Game root holding atum.lock.json")

    p_drop = sub.add_parser("drop", help="Remove a mounted place cleanly")
    p_drop.add_argument("id", help="Place ID to drop")
    p_drop.add_argument("--engine", type=Path, help="Atum World clone to check engine ancestry")
    p_drop.add_argument("--root", type=Path, default=Path("."), help="Game root holding atum.lock.json")

    p_list = sub.add_parser("list", help="List pinned places")
    p_list.add_argument("--root", type=Path, default=Path("."), help="Game root holding places.lock.json")

    args = parser.parse_args(words)
    engine_repo = getattr(args, "engine", None) or (Path(os.environ["ENGINE"]) if os.environ.get("ENGINE") else None)
    if args.cmd == "take":
        take(
            args.root, args.repo, args.commit,
            branch=args.branch, store_where=args.store,
            mirror=args.mirror, cache=args.cache, offline=args.offline,
            engine_repo=engine_repo, project=args.project,
        )
    elif args.cmd == "check":
        check(args.root, args.ids, engine_repo=engine_repo)
    elif args.cmd == "drop":
        drop(args.root, args.id, engine_repo=engine_repo)
    elif args.cmd == "list":
        list_places(args.root)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except (PlaceError, engine.Pin, store.Trouble, OSError) as wrong:
        raise SystemExit(str(wrong))
