extends Node

signal focus_lost

var _browser_window: JavaScriptObject
var _document: JavaScriptObject
var _canvas: JavaScriptObject
var _blur_callback: JavaScriptObject
var _visibility_callback: JavaScriptObject

func _ready() -> void:
	get_window().focus_exited.connect(_on_native_focus_lost)
	if OS.has_feature("web"):
		# Web can miss the initial native window-focus transition. Listen to the
		# actual DOM lifecycle too, including hidden tabs where no blur is sent.
		_browser_window = JavaScriptBridge.get_interface("window")
		_document = JavaScriptBridge.get_interface("document")
		_canvas = _document.querySelector("canvas")
		_blur_callback = JavaScriptBridge.create_callback(_on_browser_blur)
		_visibility_callback = JavaScriptBridge.create_callback(_on_visibility_changed)
		_browser_window.addEventListener("blur", _blur_callback)
		if _canvas != null:
			_canvas.addEventListener("blur", _blur_callback)
		_document.addEventListener("visibilitychange", _visibility_callback)

func _on_native_focus_lost() -> void:
	focus_lost.emit()

func _on_browser_blur(_arguments: Array) -> void:
	focus_lost.emit()

func _on_visibility_changed(_arguments: Array) -> void:
	if _document.hidden:
		focus_lost.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focus_lost.emit()

func _exit_tree() -> void:
	if _browser_window != null:
		_browser_window.removeEventListener("blur", _blur_callback)
		_document.removeEventListener("visibilitychange", _visibility_callback)
		if _canvas != null:
			_canvas.removeEventListener("blur", _blur_callback)
