extends Button

var accent := Color("#b78d56")
var primary := false
var panel := false

func _ready() -> void:
	flat = true
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	if panel:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = FOCUS_NONE
	else:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for event in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
			event.connect(queue_redraw)

func box(x: int,y: int,w: int,h: int,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _draw() -> void:
	var w := int(size.x)
	var h := int(size.y)
	var hot := not panel and (is_hovered() or has_focus())
	var rim := accent.lightened(0.32) if hot else accent
	var fill := Color("#17172c") if panel else (Color("#783d2d") if primary else Color("#26273e"))
	if hot:
		fill = fill.lightened(0.12)
	if button_pressed:
		fill = fill.darkened(0.3)
	var ink := Color("#100e20")
	box(4,0,w-8,h+4,ink)
	box(0,4,w,h-4,ink)
	box(6,3,w-12,h-6,rim)
	box(3,6,w-6,h-12,rim)
	box(6,6,w-12,h-12,fill)
	box(7,7,w-14,2,fill.lightened(0.18))
	box(7,h-10,w-14,3,fill.darkened(0.42))
	if panel:
		draw_rect(Rect2(12,12,w-24,h-24),accent.darkened(0.52),false,2)
	for x in [10,w-10]:
		for y in ([10,h-10] if panel else [h/2]):
			box(x-5,y-3,10,6,ink)
			box(x-3,y-5,6,10,ink)
			box(x-3,y-2,6,4,rim)
			box(x-2,y-3,4,6,rim)
			box(x-1,y-2,2,2,Color("#fff2bc"))
