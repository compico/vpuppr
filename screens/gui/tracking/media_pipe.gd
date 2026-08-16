extends "res://screens/gui/tracking/tracking_gui.gd"

#-----------------------------------------------------------------------------#
# Builtin functions
#-----------------------------------------------------------------------------#

var _camera_extension: CameraServerExtension
var _camera_feed = null
var _camera_formats: Array[Dictionary] = []
var _camera_viewport: SubViewport = null
var _camera_texture: CameraTexture = null
var _camera_texture_rect: TextureRect = null
var _selected_format := -1

@onready var feed_select: OptionButton = $FeedSelect
@onready var format_select: OptionButton = $FormatSelect

func _ready() -> void:
	start.pressed.connect(_start_tracking)

	feed_select.item_selected.connect(_feed_selected)
	format_select.item_selected.connect(_format_selected)

	CameraServer.camera_feeds_updated.connect(_update_feeds)

	if OS.get_name() == "Windows":
		_camera_extension = CameraServerExtension.new()

		if not _camera_extension.permission_granted():
			_camera_extension.request_permission()

	CameraServer.monitoring_feeds = true

	await get_tree().process_frame
	_update_feeds()

func _update_feeds() -> void:
	feed_select.clear()
	format_select.clear()

	_camera_feed = null
	_camera_formats.clear()

	var feeds = CameraServer.feeds()

	if feeds.is_empty():
		feed_select.add_item("Camera not found", 0)
		feed_select.disabled = true
		format_select.disabled = true
		start.disabled = true
		return

	feed_select.disabled = false

	for feed in feeds:
		feed_select.add_item(
			feed.get_name(),
			feed.get_id()
		)

	feed_select.select(0)
	_feed_selected(0)

func _feed_selected(index: int) -> void:
	format_select.clear()
	start.disabled = true
	_selected_format = -1
	_camera_formats.clear()
	_camera_feed = null

	var feeds = CameraServer.feeds()

	if index < 0 or index >= feeds.size():
		return

	var feed = feeds[index]

	print("Selected feed: ", feed.get_name())
	print("Feed ID: ", feed.get_id())
	print("Feed type: ", feed.get_class())

	var formats = feed.get_formats()

	print("Formats count: ", formats.size())

	if formats.is_empty():
		format_select.add_item("No formats")
		format_select.disabled = true
		return

	_camera_feed = feed

	for format in formats:
		_camera_formats.append(format)

		var fps := 0.0

		if format.has("framerate_numerator"):
			fps = float(format["framerate_numerator"]) / float(format["framerate_denominator"])
		elif format.has("frame_numerator"):
			fps = float(format["frame_numerator"]) / float(format["frame_denominator"])

		var text := "%s %dx%d @ %.1f FPS" % [
			format.get("format", "?"),
			format.get("width", 0),
			format.get("height", 0),
			fps
		]

		format_select.add_item(text)

	format_select.disabled = false
	format_select.select(0)
	_format_selected(0)

func _format_selected(index: int) -> void:
	_selected_format = index
	start.disabled = _camera_feed == null or index < 0

func _start_tracking() -> void:
	if _camera_feed == null:
		return

	if _selected_format < 0:
		return

	_camera_viewport = SubViewport.new()
	_camera_viewport.size = Vector2i(640, 480)
	_camera_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	_camera_texture = CameraTexture.new()
	_camera_texture.camera_feed_id = _camera_feed.get_id()
	_camera_texture.which_feed = CameraServer.FEED_RGBA_IMAGE

	_camera_texture_rect = TextureRect.new()
	_camera_texture_rect.texture = _camera_texture
	_camera_texture_rect.size = Vector2(640, 480)

	_camera_viewport.add_child(_camera_texture_rect)
	add_child(_camera_viewport)

	var data := {
		"camera_feed": _camera_feed,
		"camera_format": _selected_format,
		"camera_viewport": _camera_viewport,
	}

	started.emit(
		AbstractTracker.Trackers.MEDIA_PIPE,
		data
	)

func get_camera_feed() -> Variant:
	return _camera_feed

func get_camera_format() -> int:
	return _selected_format

func stop_camera_viewport() -> void:
	if _camera_viewport != null:
		_camera_viewport.queue_free()
		_camera_viewport = null

	_camera_texture = null
	_camera_texture_rect = null

#-----------------------------------------------------------------------------#
# Private functions
#-----------------------------------------------------------------------------#

#-----------------------------------------------------------------------------#
# Public functions
#-----------------------------------------------------------------------------#

func get_type() -> Trackers:
	return Trackers.MEDIA_PIPE
