extends Sprite2D

const SETTINGS := "user://photo_frame.cfg"
const PHOTO := "user://frame_photo.png"
const WOOD := preload("res://assets/photo_frame/wood.png")
const DEFAULT := preload("res://assets/photo_frame/default.jpg")
var settings := ConfigFile.new()
var photo: Texture2D = DEFAULT
var zoom := 1.0
var focus := Vector2(0.5,0.5)
var shown := true
var editor := Window.new()
var picker := FileDialog.new()
var preview := Sprite2D.new()
var sliders: Array[HSlider] = []
var message := Label.new()
var character: Character

func _ready() -> void:
	texture = WOOD
	set_meta("photo_frame_bounds", true)
	centered = false
	settings.load(SETTINGS)
	shown = settings.get_value("frame","shown",true)
	zoom = clampf(settings.get_value("frame","zoom",1.0),1,4)
	focus = settings.get_value("frame","focus",focus)
	if FileAccess.file_exists(PHOTO):
		var img := Image.load_from_file(PHOTO)
		if img != null and not img.is_empty():
			photo = ImageTexture.create_from_image(img)
	_build_editor()
	_refresh()
	_process(0)

func _process(_delta: float) -> void:
	if character == null: return
	var bounds := character.get_screen_bounds()
	var side := bounds.size.y * 0.82
	scale = Vector2.ONE * side / WOOD.get_width()
	global_position = bounds.position + Vector2(-side-8,bounds.size.y-side)
	visible = shown

func _build_editor() -> void:
	editor.visible = false
	editor.title = "编辑相框"
	editor.size = Vector2i(340,460)
	add_child(editor)
	editor.close_requested.connect(editor.hide)
	var box := VBoxContainer.new()
	editor.add_child(box)
	box.position = Vector2(20,12)
	box.size.x = 300
	box.theme = PixelDialogSkin.create_theme()
	var canvas := Control.new()
	canvas.custom_minimum_size.y = 150
	box.add_child(canvas)
	preview.texture = WOOD
	preview.position = Vector2(150,75)
	preview.scale = Vector2.ONE * 146 / WOOD.get_width()
	canvas.add_child(preview)
	for caption in ["照片缩放","照片水平位置","照片垂直位置"]:
		var label := Label.new()
		label.text = caption
		box.add_child(label)
		var slider := HSlider.new()
		slider.min_value = 1 if sliders.is_empty() else 0
		slider.max_value = 4 if sliders.is_empty() else 1
		slider.step = 0.01
		box.add_child(slider)
		sliders.append(slider)
		slider.value_changed.connect(_adjust)
	var upload := Button.new()
	upload.text = "上传图片"
	box.add_child(upload)
	var toggle := CheckButton.new()
	toggle.text = "显示相框"
	toggle.button_pressed = shown
	box.add_child(toggle)
	toggle.toggled.connect(func(value: bool): shown = value; _save())
	box.add_child(message)
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.jpg,*.jpeg,*.png,*.webp ; 图片"])
	editor.add_child(picker)
	upload.pressed.connect(func(): picker.popup_centered_ratio(0.7))
	picker.file_selected.connect(_upload)
	
func open_editor() -> void:
	editor.popup_centered()

func _adjust(_value: float) -> void:
	zoom = sliders[0].value
	focus = Vector2(sliders[1].value,sliders[2].value)
	_refresh()
	_save()

func _refresh() -> void:
	sliders[0].set_value_no_signal(zoom)
	sliders[1].set_value_no_signal(focus.x)
	sliders[2].set_value_no_signal(focus.y)
	var source := photo.get_size()
	var crop := minf(source.x,source.y)/zoom
	var region := Rect2((source-Vector2.ONE*crop)*focus,Vector2.ONE*crop)
	for border: Sprite2D in [self,preview]:
		var pic := border.get_node_or_null("Photo") as Sprite2D
		if pic == null:
			pic = Sprite2D.new()
			pic.name = "Photo"
			pic.show_behind_parent = true
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			border.add_child(pic)
		pic.texture = photo
		pic.region_enabled = true
		pic.region_rect = region
		pic.region_filter_clip_enabled = true
		pic.position = Vector2.ZERO if border.centered else WOOD.get_size()/2
		pic.scale = Vector2.ONE * WOOD.get_width()*0.86/crop

func _upload(path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		message.text = "无法读取这张图片"
		return
	if img.save_png(PHOTO+".tmp") != OK or DirAccess.rename_absolute(PHOTO+".tmp",PHOTO) != OK:
		message.text = "照片保存失败"
		return
	photo = ImageTexture.create_from_image(img)
	zoom = 1
	focus = Vector2(0.5,0.5)
	_refresh()
	_save()
	message.text = "已更换照片"

func _save() -> void:
	settings.set_value("frame","shown",shown)
	settings.set_value("frame","zoom",zoom)
	settings.set_value("frame","focus",focus)
	settings.save(SETTINGS)
