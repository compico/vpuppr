class_name MediaPipe
extends AbstractTracker

const TASK_FILE := &"res://addons/GDMP/face_landmarker_v2_with_blendshapes.task"

var _task: MediaPipeFaceLandmarker = null
var _camera_feed: Variant = null
var _camera_viewport: SubViewport = null


#-----------------------------------------------------------------------------#
# Public functions
#-----------------------------------------------------------------------------#

static func get_name() -> StringName:
	return &"MediaPipe"


static func get_type() -> Trackers:
	return Trackers.MEDIA_PIPE


static func start(_data: Resource, camera_data: Variant = null) -> AbstractTracker:
	var r := MediaPipe.new()

	if camera_data == null:
		push_error("MediaPipe: camera data is missing")
		return null

	r._camera_feed = camera_data.get("camera_feed")
	r._camera_viewport = camera_data.get("camera_viewport")

	var camera_format: int = camera_data.get("camera_format", -1)

	if r._camera_feed == null:
		push_error("MediaPipe: camera feed is null")
		return null

	if r._camera_viewport == null:
		push_error("MediaPipe: camera viewport is null")
		return null

	if camera_format < 0:
		push_error("MediaPipe: camera format is invalid")
		return null

	if not r._camera_feed.set_format(camera_format, {}):
		push_error("MediaPipe: failed to set camera format")
		return null

	var delegate := MediaPipeTaskBaseOptions.DELEGATE_CPU

	var base_options := MediaPipeTaskBaseOptions.new()
	base_options.delegate = delegate

	var file := FileAccess.open(TASK_FILE, FileAccess.READ)
	if file == null:
		push_error("MediaPipe: failed to open task file")
		return null

	base_options.model_asset_buffer = file.get_buffer(file.get_length())

	var task := MediaPipeFaceLandmarker.new()

	task.initialize(
		base_options,
		MediaPipeVisionTask.RUNNING_MODE_LIVE_STREAM,
		1,
		0.5,
		0.5,
		0.5,
		true,
		true
	)

	r._task = task

	r._task.result_callback.connect(
		func(
			result: MediaPipeFaceLandmarkerResult,
			_image: MediaPipeImage,
			_timestamp_ms: int
		) -> void:
			if result.facial_transformation_matrixes.is_empty():
				return

			if result.face_blendshapes.is_empty():
				return

			r.data_received.emit(
				result.facial_transformation_matrixes[0],
				result.face_blendshapes[0].categories
			)
	)

	r._camera_feed.frame_changed.connect(r._camera_frame_changed)

	r._camera_feed.feed_is_active = true
	print("MediaPipe camera activated")

	return r


func _camera_frame_changed() -> void:
	if _camera_viewport == null:
		return

	await RenderingServer.frame_post_draw

	if _camera_viewport == null:
		return

	var texture := _camera_viewport.get_texture()
	if texture == null:
		return

	var image: Image = texture.get_image()
	if image == null:
		return

	image.convert(Image.FORMAT_RGB8)

	var media_image := MediaPipeImage.new()
	media_image.set_image(image)

	if media_image.is_gpu_image():
		media_image.convert_to_cpu()

	_task.detect_async(
		media_image,
		Time.get_ticks_msec()
	)


func stop() -> Error:
	if _camera_feed != null:
		if _camera_feed.frame_changed.is_connected(_camera_frame_changed):
			_camera_feed.frame_changed.disconnect(_camera_frame_changed)

		_camera_feed.feed_is_active = false

	_camera_viewport = null
	_camera_feed = null
	_task = null

	return OK
