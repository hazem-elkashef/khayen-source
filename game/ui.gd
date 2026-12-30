class_name UI
# Shared look for every screen: dark wood and brass.
const BR=Color(.86,.60,.28); const INK=Color(.97,.88,.68); const WOOD=Color(.105,.062,.036)
static var th:Theme
static func st(bg:Color,b:Color=BR,w:=3,r:=16,px:=18,py:=8)->StyleBoxFlat:
	var s=StyleBoxFlat.new(); s.bg_color=bg; s.border_color=b; s.set_border_width_all(w); s.set_corner_radius_all(r); s.content_margin_left=px; s.content_margin_right=px; s.content_margin_top=py; s.content_margin_bottom=py; return s
static func theme()->Theme:
	if th: return th
	th=Theme.new(); var fv=FontVariation.new(); fv.base_font=load("res://assets/font.ttf"); fv.fallbacks=[ThemeDB.fallback_font]; th.default_font=fv; th.default_font_size=24
	th.set_stylebox("normal","Button",st(Color(.22,.125,.065))); th.set_stylebox("hover","Button",st(Color(.22,.125,.065))); th.set_stylebox("pressed","Button",st(Color(.44,.26,.12))); th.set_stylebox("disabled","Button",st(Color(.13,.10,.085),Color(.36,.29,.2))); th.set_stylebox("focus","Button",StyleBoxEmpty.new())
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: th.set_color(k,"Button",INK)
	th.set_color("font_disabled_color","Button",Color(.55,.48,.38)); th.set_color("font_color","Label",INK)
	th.set_stylebox("panel","PanelContainer",st(Color(WOOD,.97),BR,4,20,22,16)); th.set_stylebox("normal","LineEdit",st(Color(.93,.86,.70),Color(.50,.34,.16),3,12,14,6)); th.set_stylebox("focus","LineEdit",st(Color(1,.95,.82),BR,4,12,14,6)); th.set_color("font_color","LineEdit",Color(.16,.09,.04)); th.set_color("font_placeholder_color","LineEdit",Color(.45,.36,.26)); th.set_color("caret_color","LineEdit",Color(.4,.1,.05))
	return th
static func lab(t:String,z:=24,c:=INK,al:=HORIZONTAL_ALIGNMENT_CENTER)->Label: var l=Label.new(); l.text_direction=Control.TEXT_DIRECTION_RTL; l.text=t; l.add_theme_font_size_override("font_size",z); l.add_theme_color_override("font_color",c); l.horizontal_alignment=al; l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; return l
static func btn(t:String,f:Callable,w:=0,h:=64,z:=24)->Button: var b=Button.new(); b.text_direction=Control.TEXT_DIRECTION_RTL; b.text=t; b.focus_mode=Control.FOCUS_NONE; b.custom_minimum_size=Vector2(w,h); b.add_theme_font_size_override("font_size",z); b.pressed.connect(f); return b
static func full(c:Control)->Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func root(dim:=0.0)->Control:
	var r=full(Control.new()); r.theme=theme(); r.layout_direction=Control.LAYOUT_DIRECTION_RTL
	if dim>0: var k=ColorRect.new(); k.color=Color(0,0,0,dim); full(k); r.add_child(k)
	return r
static func edit(ph:String,tx:String,mx:int)->LineEdit:
	var e=LineEdit.new(); e.placeholder_text=ph; e.text=tx; e.max_length=mx; e.custom_minimum_size=Vector2(260,60); e.alignment=HORIZONTAL_ALIGNMENT_CENTER; e.text_submitted.connect(func(_x): e.release_focus()); KB.attach(e); return e
