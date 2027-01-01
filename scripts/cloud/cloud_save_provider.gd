class_name CloudSaveProvider
extends RefCounted
## Provider-independent contract for a future cloud backend. This base class is the offline provider:
## every call reports "unavailable", and local play never depends on it.

const UNAVAILABLE := "Cloud sync is not part of this version."


func is_available() -> bool: return false
func sign_in(_method: String) -> Dictionary: return {"ok": false, "error": UNAVAILABLE}
func sign_out() -> Dictionary: return {"ok": false, "error": UNAVAILABLE}
func upload_snapshot(_bytes: PackedByteArray, _meta: Dictionary) -> Dictionary: return {"ok": false, "error": UNAVAILABLE}
func fetch_metadata() -> Dictionary: return {"ok": false, "error": UNAVAILABLE}
func download(_snapshot_id: String) -> Dictionary: return {"ok": false, "error": UNAVAILABLE}
func list_backups() -> Array: return []
func sync_state() -> String: return "local_only"
