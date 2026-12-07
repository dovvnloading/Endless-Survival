extends RefCounted
## Narrow browser-page adapter. Native builds never obtain a JavaScript interface.
## The page can request persistence/help actions, never simulation commands or edits.

signal action_requested(action: String, text: String)

const PAGE_ACTIONS := ["save", "load", "export", "import", "help"]

var _page: JavaScriptObject
## Godot requires a retained reference for the JavaScript callback's lifetime.
var _callback: JavaScriptObject

func activate() -> void:
	if not OS.has_feature("web") or _page != null:
		return
	_page = JavaScriptBridge.get_interface("endlessSurvival")
	if _page == null:
		push_warning("Browser page controls are unavailable; in-game controls remain active.")
		return
	_callback = JavaScriptBridge.create_callback(_on_page_action)
	_page.ready(_callback, OS.is_userfs_persistent())

func update(summary: Dictionary) -> void:
	if _page != null:
		_page.update(JSON.stringify(summary, "", true))

func notify(message: String) -> void:
	if _page != null:
		_page.notify(message)

func download_watch(validated_text: String) -> void:
	if _page != null:
		_page.downloadWatch(validated_text)

func _on_page_action(arguments: Array) -> void:
	if arguments.is_empty() or arguments.size() > 2 or not arguments[0] is String:
		return
	var action: String = arguments[0]
	if action not in PAGE_ACTIONS:
		return
	var text: String = ""
	if arguments.size() == 2 and arguments[1] != null:
		if not arguments[1] is String:
			return
		text = arguments[1]
	if action == "import" and (arguments.size() != 2 or not arguments[1] is String):
		notify("Choose a watch file before importing.")
		return
	action_requested.emit(action, text)
