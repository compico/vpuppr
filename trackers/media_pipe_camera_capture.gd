class_name MediaPipeCameraCapture
extends Node

signal frame_received(image: MediaPipeImage, timestamp_ms: int)

var camera_feed: CameraFeed
var camera_viewport: SubViewport
var camera_texture: TextureRect
var camera_extension: CameraServerExtension


func start(feed: CameraFeed) -> void:
	camera_feed = feed

	camera_viewport = SubViewport.new()
	camera_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(camera_viewport)

	camera_texture = TextureRect.new()
	camera_viewport.add_child(camera_texture)

	camera_feed.format_changed.connect(_camera_format_changed)
	camera_feed.frame_changed.connect(_camera_frame_changed, CONNECT_DEFERRED)

	camera_feed.feed_is_active = true

	_camera_format_changed()


func stop() -> void:
	if camera_feed == null:
		return

	camera_feed.feed_is_active = false

	if camera_feed.format_changed.is_connected(_camera_format_changed):
		camera_feed.format_changed.disconnect(_camera_format_changed)

	if camera_feed.frame_changed.is_connected(_camera_frame_changed):
		camera_feed.frame_changed.disconnect(_camera_frame_changed)

	camera_feed = null


func _camera_format_changed() -> void:
	if camera_feed == null:
		return

	match camera_feed.get_datatype():
		CameraFeed.FEED_RGB:
			var texture := CameraTexture.new()
			texture.camera_feed_id = camera_feed.get_id()
			texture.which_feed = CameraServer.FEED_RGBA_IMAGE

			camera_texture.texture = texture
			camera_viewport.size = texture.get_size()

		CameraFeed.FEED_YCBCR:
			var texture := CameraTexture.new()
			texture.camera_feed_id = camera_feed.get_id()
			texture.which_feed = CameraServer.FEED_YCBCR_IMAGE

			camera_texture.texture = texture
			camera_viewport.size = texture.get_size()

		_:
			push_error("Unsupported camera feed datatype: %s" % camera_feed.get_datatype())


func _camera_frame_changed() -> void:
	await RenderingServer.frame_post_draw

	if camera_feed == null:
		return

	var texture := camera_viewport.get_texture()
	if texture == null:
		return

	var image := texture.get_image()
	if image == null:
		return

	image.convert(Image.FORMAT_RGB8)

	var media_image := MediaPipeImage.new()
	media_image.set_image(image)

	frame_received.emit(
		media_image,
		Time.get_ticks_msec()
	)