extends Window

const FILE := "user://gift-100.json"
const DONE := "user://gift-100.received"
const HASH := "0ac7f91505e1172d237c9be7aaa47019e59ea9ecbec65efdcd2a8e3b5fe44041"
const URL := "https://github.com/Azugawa/Personality_DeskPet/releases/download/v0.4.0/gift-100.json"
var preview := false
var content: Dictionary
var stage := 0
var action := Button.new()
var artwork := Control.new()
var portrait := TextureRect.new()
var reveal := 0.0

func _ready() -> void:
	hide()
	preview = OS.has_feature("editor")
	if preview and not "--preview-gift" in OS.get_cmdline_user_args():
		return
	var path := FILE
	if preview:
		path = ProjectSettings.globalize_path("res://../celebrations/gift-100.json")
	elif FileAccess.file_exists(DONE):
		if FileAccess.file_exists(FILE):
			DirAccess.remove_absolute(FILE)
		return
	elif FileAccess.get_sha256(FILE) != HASH:
		var request := HTTPRequest.new()
		add_child(request)
		request.timeout = 15
		request.body_size_limit = 8388608
		if request.request(URL) != OK:
			request.queue_free()
			return
		var result: Array = await request.request_completed
		request.queue_free()
		if result[0] != HTTPRequest.RESULT_SUCCESS or result[1] != 200:
			return
		var bytes: PackedByteArray = result[3]
		var digest := HashingContext.new()
		digest.start(HashingContext.HASH_SHA256)
		digest.update(bytes)
		if digest.finish().hex_encode() != HASH:
			return
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		if file == null:
			return
		file.store_buffer(bytes)
		file.close()
	if FileAccess.get_sha256(path) != HASH:
		return
	content = JSON.parse_string(FileAccess.get_file_as_string(path))
	title = "何爪爪 · 给你的第 100 天"
	size = Vector2i(440, 550)
	unresizable = true
	borderless = true
	var background := ColorRect.new()
	background.size = Vector2(size)
	background.color = Color("#382539")
	add_child(background)
	add_child(artwork)
	artwork.draw.connect(_draw_sparks)
	var source := Image.new()
	source.load_png_from_buffer(Marshalls.base64_to_raw(content.offer_atlas))
	frames.atlas = ImageTexture.create_from_image(source)
	cell = Vector2(source.get_width()/4.0, source.get_height()/2.0)
	_show_frame(0)
	portrait.texture = frames
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.position = Vector2(56,90)
	portrait.size = Vector2(328,328)
	add_child(portrait)
	add_child(action)
	action.position = Vector2(70, 462)
	action.size = Vector2(300, 46)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#753f49")
	style.set_corner_radius_all(23)
	style.shadow_size = 4
	style.shadow_color = Color("#46202d44")
	for state in ["normal","hover","pressed","disabled","focus"]:
		action.add_theme_stylebox_override(state, style)
	action.add_theme_color_override("font_color", Color("#fff3dc"))
	action.text = content.invitation
	action.pressed.connect(_advance)
	close_requested.connect(hide)
	popup_centered()

var frames := AtlasTexture.new()
var cell := Vector2.ZERO

func _show_frame(index: int) -> void:
	frames.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * cell, cell)
var clock := 0.0
var closing := false

func _picture(key: String, pos: Vector2, extent: Vector2) -> TextureRect:
	var img := Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(content[key]))
	var node := TextureRect.new()
	node.texture = ImageTexture.create_from_image(img)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.size = extent
	node.position = pos
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

func _process(delta: float) -> void:
	if not visible or frames.atlas == null:
		return
	clock += delta
	portrait.position.y = 90 + 2 * sin(clock * 2.1)
	artwork.queue_redraw()

func _advance() -> void:
	if closing:
		return
	if stage == 2:
		closing = true
		if not preview:
			var marker := FileAccess.open(DONE, FileAccess.WRITE)
			if marker == null:
				closing = false
				return
			marker.store_8(1)
			marker.close()
			DirAccess.remove_absolute(FILE)
		queue_free()
		return
	stage += 1
	action.disabled = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if stage == 1:
		action.text = content.offer
		tween.tween_method(func(t: float): _show_frame(mini(7, floori(t))), 0.0, 7.99, 1.55)
		tween.parallel().tween_property(self, "reveal", 1.0, 2.2).set_delay(0.25)
	else:
		action.text = content.accept
		var sheet := _picture("stationery", Vector2(0,550), Vector2(size))
		add_child(sheet)
		move_child(action,-1)
		var letter := Label.new()
		letter.position = Vector2(47, 66)
		letter.size.x = 346
		letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		letter.text = content.letter
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["KaiTi","STKaiti","Microsoft YaHei"])
		letter.add_theme_font_override("font",font)
		letter.add_theme_font_size_override("font_size", 21)
		letter.add_theme_constant_override("line_spacing",4)
		letter.add_theme_color_override("font_color",Color("#533d36"))
		sheet.add_child(letter)
		letter.modulate.a = 0
		tween.tween_property(sheet,"position:y",0.0,1.15)
		tween.tween_property(letter,"modulate:a",1.0,0.85)
	tween.tween_callback(func(): action.disabled = false)

func _draw_sparks() -> void:
	if stage == 2:
		return
	for i in 36:
		var x := fmod(i * 127.1 + 5*sin(clock+i),440.0)
		var y := fposmod(i*89.3-clock*(4+i%5),550.0)
		artwork.draw_circle(Vector2(x,y),1.2,Color(1,0.85,0.7,0.25+0.2*sin(clock+i)),true,-1,true)
	if stage != 1:
		return
	for strand in 2:
		var last := Vector2.ZERO
		for i in range(1 + int(144 * reveal)):
			var t := TAU*i/144.0
			var h := Vector2(16*pow(sin(t),3), -13*cos(t)+5*cos(2*t)+2*cos(3*t)+cos(4*t))
			var point := Vector2(220,202) + h*(11.1+0.17*sin(clock*3)+strand*0.42*sin(t*6+clock*2))
			var gold := Color("#ffd9a1") if strand else Color("#fb85ac")
			if i > 0:
				artwork.draw_line(last,point,Color(gold,0.09),9,true)
				artwork.draw_line(last,point,Color(gold,0.8),1.5,true)
			if i % 11 == 0:
				var radius := 2.5 + 2*sin(clock*3+i)
				artwork.draw_line(point-Vector2.UP*radius,point+Vector2.UP*radius,gold,1.6,true)
				artwork.draw_line(point-Vector2.RIGHT*radius,point+Vector2.RIGHT*radius,gold,1.6,true)
			last = point