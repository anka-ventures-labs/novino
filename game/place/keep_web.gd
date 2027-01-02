extends "res://addons/anka_world/interface/keep.gd"
## Browser persistence over interface/keep.gd: mirrors each verified ATUMKEEP save
## synchronously into localStorage (for 0 ms close/reload and pagehide survival),
## records deletion tombstones so deletes last across reloads, and immediately
## requests serialized IDBFS flushes with re-queueing and completion tracking.
## Desktop never instantiates this class (see game/web.gd:make_keep).
## To be folded into the engine with docs/engine-wishes/08-browser-saves.md.

const STORAGE_BLOCKED := "This browser blocked saving"
const _PREFIX := "novino-keep:"

const _HELPER_JS := """(() => {
if (window.__novinoKeep) return;
const st = { requested: 0, completed: 0, syncing: false, dirty: false, lastError: '', lastDoneMs: 0, idbOk: true };
let forceCb = null, errCb = null, hooked = false;
function hookIDB() {
  if (hooked || typeof IDBDatabase === 'undefined') return;
  hooked = true;
  const origTx = IDBDatabase.prototype.transaction;
  IDBDatabase.prototype.transaction = function(names, mode, ...rest) {
    const list = Array.isArray(names) ? names : [names];
    const isIdbfsWrite = mode === 'readwrite' && list.includes('FILE_DATA');
    let tx;
    try {
      tx = origTx.call(this, names, mode, ...rest);
    } catch (e) {
      if (isIdbfsWrite) {
        st.syncing = false;
        const msg = String(e?.name || e?.message || 'IDBTransactionFailed');
        st.lastError = msg;
        st.idbOk = false;
        if (errCb) { try { errCb(msg); } catch {} }
      }
      throw e;
    }
    try {
      if (isIdbfsWrite) {
        const gen = st.requested;
        st.syncing = true;
        tx.addEventListener('complete', () => {
          st.syncing = false;
          st.completed = Math.max(st.completed, gen);
          st.lastError = '';
          st.lastDoneMs = Date.now();
          st.idbOk = true;
          if (errCb) { try { errCb(''); } catch {} }
          if (st.requested > st.completed || st.dirty) { st.dirty = false; followUp(); }
        });
        const onFail = () => {
          st.syncing = false;
          const msg = String(tx.error?.name || tx.error?.message || 'IDBTransactionFailed');
          st.lastError = msg;
          if (msg === 'QuotaExceededError' || msg === 'SecurityError' || msg === 'InvalidStateError') st.idbOk = false;
          if (errCb) { try { errCb(msg); } catch {} }
        };
        tx.addEventListener('abort', onFail);
        tx.addEventListener('error', onFail);
      }
    } catch {}
    return tx;
  };
}
function runAtum() {
  st.syncing = true;
  const gen = st.requested;
  Promise.resolve(window.atumSyncFS()).then((err) => {
    st.syncing = false;
    if (err) {
      const msg = String(err?.name || err?.message || err);
      st.lastError = msg;
      if (msg.includes('Quota') || msg.includes('Security')) st.idbOk = false;
      if (errCb) { try { errCb(msg); } catch {} }
    } else {
      st.completed = Math.max(st.completed, gen);
      st.lastError = '';
      st.lastDoneMs = Date.now();
      st.idbOk = true;
      if (errCb) { try { errCb(''); } catch {} }
      if (st.requested > st.completed || st.dirty) { st.dirty = false; runAtum(); }
    }
  });
}
function followUp() {
  if (typeof window.atumSyncFS === 'function') runAtum();
  else if (forceCb) setTimeout(() => { try { forceCb(); } catch {} }, 0);
}
function triggerSync() {
  st.requested++;
  if (typeof window.atumSyncFS === 'function') {
    if (st.syncing) { st.dirty = true; return 'queued'; }
    runAtum();
    return 'started';
  }
  if (st.syncing) { st.dirty = true; return 'queued'; }
  if (forceCb) { try { forceCb(); } catch {} }
  return 'requested';
}
hookIDB();
try { navigator.storage?.persist?.().catch(() => {}); } catch {}
window.__novinoKeep = {
  setCallbacks(f, e) { forceCb = f; errCb = e; },
  readItem(k) { try { return localStorage.getItem(k) || ''; } catch { return ''; } },
  writeItem(k, v) { try { localStorage.setItem(k, v); return true; } catch { return false; } },
  removeItem(k) { try { localStorage.removeItem(k); return true; } catch { return false; } },
  saveAndSync(k, v, persistent) {
    let lsOk = false;
    try { localStorage.setItem(k, v); lsOk = true; } catch {
      // A quota failure must leave the previous save intact. Only an
      // explicit delete should remove it when a tombstone cannot fit.
      if (v.startsWith('del:')) { try { localStorage.removeItem(k); } catch {} }
    }
    const idbOk = Boolean(persistent) && st.idbOk && !st.lastError;
    if (idbOk) triggerSync();
    return lsOk ? 1 : (idbOk ? 2 : 0);
  },
  requestSync() { return triggerSync(); },
  statusJson() {
    return JSON.stringify({
      requested: st.requested, completed: st.completed, syncing: st.syncing,
      dirty: st.dirty, synced: st.requested <= st.completed && !st.syncing && !st.dirty,
      lastError: st.lastError, lastDoneMs: st.lastDoneMs, idbOk: st.idbOk,
    });
  },
};
})()"""

static var _helper: JavaScriptObject = null
static var _force_cb: Variant = null
static var _err_cb: Variant = null
static var _idb_error := ""

var _reconciled := {}
var _warned_blocked := false


func _init(path: String, version := 1, upgrade := Callable()) -> void:
	super(path, version, upgrade)
	_bridge()


static func _bridge() -> JavaScriptObject:
	if not OS.has_feature("web"): return null
	if _helper != null: return _helper
	JavaScriptBridge.eval(_HELPER_JS, true)
	_helper = JavaScriptBridge.get_interface("__novinoKeep")
	if _helper:
		_force_cb = JavaScriptBridge.create_callback(func(_args): JavaScriptBridge.force_fs_sync())
		_err_cb = JavaScriptBridge.create_callback(func(args): _idb_error = str(args[0]) if args.size() > 0 else "IDBError")
		_helper.setCallbacks(_force_cb, _err_cb)
	return _helper


static func _key(path: String) -> String:
	return _PREFIX + path


func _request_sync() -> void:
	if not OS.has_feature("web") or not OS.is_userfs_persistent(): return
	var h := _bridge()
	if h: h.requestSync()
	else: JavaScriptBridge.force_fs_sync()


func sync_status() -> Dictionary:
	if not OS.has_feature("web"): return {"supported": false}
	var h := _bridge()
	if not h: return {"supported": false, "persistent": OS.is_userfs_persistent()}
	var parsed = JSON.parse_string(str(h.statusJson()))
	var out: Dictionary = parsed if parsed is Dictionary else {}
	out["supported"] = true
	out["persistent"] = OS.is_userfs_persistent()
	return out


func write(slot: String, data: Dictionary) -> bool:
	_reconcile(slot)
	if not super.write(slot, data): return false
	if not OS.has_feature("web"): return true
	var path := file(slot)
	var bytes := FileAccess.get_file_as_bytes(path)
	var h := _bridge()
	var saved := 0
	if h and not bytes.is_empty():
		saved = int(h.saveAndSync(_key(path), "b64:" + Marshalls.raw_to_base64(bytes), OS.is_userfs_persistent() and _idb_error.is_empty()))
	elif OS.is_userfs_persistent() and _idb_error.is_empty():
		JavaScriptBridge.force_fs_sync()
		saved = 2
	if saved > 0:
		_warned_blocked = false
		return true
	return _fail(STORAGE_BLOCKED)


func tick(dt: float, make: Callable, slot := "auto") -> bool:
	var ok := super.tick(dt, make, slot)
	if not ok and trouble == STORAGE_BLOCKED:
		if _warned_blocked:
			trouble = ""
			return true
		_warned_blocked = true
	return ok


func read(slot: String, like := {}) -> Dictionary:
	_reconcile(slot)
	return super.read(slot, like)


func has(slot: String) -> bool:
	_reconcile(slot)
	return super.has(slot)


func all(slots: Array) -> Array:
	for slot in slots: _reconcile(str(slot))
	return super.all(slots)


## Delete a slot and its .old backup, persisting a tombstone so it cannot resurrect on reload.
func erase(slot: String) -> bool:
	_reconcile(slot)
	trouble = ""
	var path := file(slot)
	for name in [path, path + ".old"]:
		var there := _look(name)
		if there.get("locked", false): return _bar(slot, SHUT)
		if there.get("version", 0) > _version: return _bar(slot, NEWER)
	_shut.erase(slot)
	for name in [path, path + ".old", path + ".tmp"]:
		if FileAccess.file_exists(name) and DirAccess.remove_absolute(name) != OK:
			return _fail()
	if not OS.has_feature("web"): return true
	_last = maxf(Time.get_unix_time_from_system(), _last + 1e-5)
	var h := _bridge()
	var saved := 0
	if h:
		saved = int(h.saveAndSync(_key(path), "del:%.6f" % _last, OS.is_userfs_persistent() and _idb_error.is_empty()))
	elif OS.is_userfs_persistent() and _idb_error.is_empty():
		JavaScriptBridge.force_fs_sync()
		saved = 2
	if saved > 0: return true
	return _fail(STORAGE_BLOCKED)


func _reconcile(slot: String) -> void:
	if not OS.has_feature("web") or _reconciled.has(slot): return
	_reconciled[slot] = true
	var h := _bridge()
	if not h: return
	var path := file(slot)
	var raw := str(h.readItem(_key(path)))
	if raw.is_empty(): return
	if raw.begins_with("del:"):
		_reconcile_delete(path, raw.substr(4), h)
	elif raw.begins_with("b64:"):
		_reconcile_bytes(path, raw.substr(4))


func _reconcile_delete(path: String, when_str: String, h: JavaScriptObject) -> void:
	if not when_str.is_valid_float(): return
	var del_when := float(when_str)
	if not is_finite(del_when) or del_when <= 0.0: return
	_last = maxf(_last, del_when)
	var primary := _look(path)
	var backup := _look(path + ".old")
	if primary.get("locked", false) or backup.get("locked", false): return
	if primary.get("version", 0) > _version or backup.get("version", 0) > _version: return
	if primary.get("data") != null and float(primary.get("when", -INF)) > del_when:
		# Disk has a strictly newer valid save than the deletion tombstone; keep disk and drop stale tombstone.
		h.removeItem(_key(path))
		return
	var removed := false
	for name in [path, path + ".old"]:
		if FileAccess.file_exists(name):
			var info := primary if name == path else backup
			if info.get("data") == null or float(info.get("when", -INF)) <= del_when:
				if DirAccess.remove_absolute(name) == OK: removed = true
	if removed: _request_sync()


func _reconcile_bytes(path: String, b64: String) -> void:
	var bytes := Marshalls.base64_to_raw(b64)
	var ls_info := _inspect_bytes(bytes)
	if ls_info.is_empty(): return
	var file_info := _look(path)
	var backup := _look(path + ".old")
	# Installing the mirror may rotate the primary over the backup. Apply
	# the same protection as Keep.write to both before changing either.
	for info in [file_info, backup]:
		if info.get("locked", false) or info.get("version", 0) > _version: return
	var ls_ver: int = int(ls_info.version)
	if ls_ver > _version:
		# Preserve a newer-version save from localStorage so Keep refuses to read or overwrite it.
		_install_bytes(path, bytes, file_info, ls_ver)
		return
	var ls_when: float = float(ls_info.when)
	_last = maxf(_last, ls_when)
	for info in [file_info, backup]:
		if info.get("data") != null and float(info.get("when", -INF)) >= ls_when: return
	_install_bytes(path, bytes, file_info, ls_ver)


func _install_bytes(path: String, bytes: PackedByteArray, file_info: Dictionary, expect_ver: int) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var out := FileAccess.open(tmp, FileAccess.WRITE)
	if not out: return
	out.store_buffer(bytes)
	out.flush()
	var fine := out.get_error() == OK
	out.close()
	if not fine:
		DirAccess.remove_absolute(tmp)
		return
	var check := _look(tmp)
	var valid := (int(check.get("version", 0)) == expect_ver) if expect_ver > _version else (check.get("data") != null)
	if not valid:
		DirAccess.remove_absolute(tmp)
		return
	if FileAccess.file_exists(path):
		var dest := path + (".old" if file_info.get("data") != null else ".damaged")
		if DirAccess.rename_absolute(path, dest) != OK:
			DirAccess.remove_absolute(tmp)
			return
	if DirAccess.rename_absolute(tmp, path) == OK:
		_request_sync()
	else:
		DirAccess.remove_absolute(tmp)


# Verify raw ATUMKEEP bytes in memory with the exact same magic, version, SHA-256 and WHEN checks as Keep._look.
func _inspect_bytes(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < MARK.length() + 36: return {}
	if bytes.slice(0, MARK.length()).get_string_from_ascii() != MARK: return {}
	var ver: int = bytes.decode_u32(MARK.length())
	var sum := bytes.slice(MARK.length() + 4, MARK.length() + 36)
	var body := bytes.slice(MARK.length() + 36)
	if sum != _sum(body): return {}
	if ver > _version: return {"version": ver, "data": null, "when": INF}
	var data = bytes_to_var(body)
	if not data is Dictionary: return {}
	var when: Variant = data.get(WHEN)
	if not (when is float and is_finite(when)): return {}
	return {"version": ver, "data": data, "when": when}
