extends SceneTree
var observations: Array[Dictionary] = []
func _initialize() -> void:
	_run.call_deferred()
func _sync() -> void:
	if root.content_scale_size != root.size:
		root.content_scale_size = root.size
func _settle() -> void:
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
func _run() -> void:
	root.position = Vector2i.ZERO
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var surface := ColorRect.new()
	surface.color = Color(0.1,0.7,0.2)
	surface.size = Vector2(4000,4000)
	root.add_child(surface)
	for deferred in [false,true]:
		root.size = Vector2i(1280,800)
		root.content_scale_size = root.size
		await _settle()
		root.size_changed.connect(_sync, CONNECT_DEFERRED if deferred else 0)
		root.size = Vector2i(1024,720)
		await _settle()
		root.size = Vector2i(1280,800)
		await _settle()
		var screenshot: Image = DisplayServer.screen_get_image(0)
		if screenshot == null or screenshot.is_empty():
			push_error("Native screen capture unavailable")
			quit(2)
			return
		var capture := screenshot.get_region(Rect2i(root.position,root.size))
		var left: Color = capture.get_pixel(8,400)
		var right: Color = capture.get_pixel(1271,400)
		var file := "deferred.png" if deferred else "synchronous.png"
		capture.save_png("res://reports/local/resize-probe/"+file)
		observations.append({"deferred":deferred,"file":file,"left":str(left),"right":str(right),"left_filled":left.g>0.4,"right_filled":right.g>0.4,"layout_size":str(root.content_scale_size),"window_size":str(root.size),"visible":str(root.get_visible_rect())})
		root.size_changed.disconnect(_sync)
	var report := {"observations":observations,"reproduced":not observations[0].left_filled and not observations[0].right_filled,"fixed":observations[1].left_filled and observations[1].right_filled}
	FileAccess.open("res://reports/local/resize-probe/report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print(JSON.stringify(report))
	quit(0 if report.reproduced and report.fixed else 1)
