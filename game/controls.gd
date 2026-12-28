extends RefCounted

# Physical keys are positive, mouse buttons are negative.
const GROUPS=[
	["forward","back","left","right","sprint","jump","crouch","prone"],
	["fire","aim","lean_l","lean_r","view","shoulder","mark","switch"],
	["use","bag","map","rotate","wheel","smoke","laugh","cycle","toss"]]
const NAMES={
	"forward":"前进","back":"后退","left":"向左移动","right":"向右移动",
	"sprint":"奔跑 / 起身","jump":"跳跃 / 起身","crouch":"下蹲 / 滑铲","prone":"趴下",
	"fire":"开火","aim":"瞄准","lean_l":"向左探头","lean_r":"向右探头",
	"view":"切换视角","shoulder":"左右换肩","mark":"准星标记",
	"use":"搜索 / 交互","bag":"背包","map":"行动地图","rotate":"换弹 / 旋转",
	"switch":"切换武器","cycle":"切换投掷物","toss":"投掷","wheel":"补给轮盘","smoke":"泡沫幕布","laugh":"捧腹大笑"}
const DEFAULTS={
	"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,
	"sprint":KEY_SHIFT,"jump":KEY_SPACE,"crouch":KEY_C,"prone":KEY_Z,
	"fire":-MOUSE_BUTTON_LEFT,"aim":-MOUSE_BUTTON_RIGHT,"lean_l":KEY_Q,"lean_r":KEY_E,
	"view":KEY_V,"shoulder":KEY_X,"mark":-MOUSE_BUTTON_MIDDLE,
	"use":KEY_F,"bag":KEY_TAB,"map":KEY_M,"rotate":KEY_R,
	"wheel":KEY_5,"smoke":KEY_2,"laugh":KEY_G,"switch":KEY_1,"cycle":KEY_3,"toss":KEY_4}
const SPECIAL={
	-MOUSE_BUTTON_LEFT:"左键",-MOUSE_BUTTON_RIGHT:"右键",-MOUSE_BUTTON_MIDDLE:"中键",
	-MOUSE_BUTTON_XBUTTON1:"侧键 1",-MOUSE_BUTTON_XBUTTON2:"侧键 2",
	KEY_SPACE:"空格",KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",KEY_ALT:"Alt",KEY_TAB:"Tab",
	KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_ENTER:"Enter",
	KEY_BACKSPACE:"退格",KEY_DELETE:"Del",KEY_CAPSLOCK:"大写锁定",KEY_PAGEUP:"PgUp",KEY_PAGEDOWN:"PgDn"}
var keys=DEFAULTS.duplicate()
var reverse={}
var down={}
var capture=""
var conflict=""
var reset_pending=false
var trial=false
var note=""
var warning=false

func _init():
	rebuild()

func rebuild():
	down.clear()
	reverse.clear()
	for id in keys:reverse[keys[id]]=id

func leave():
	down.clear()
	capture=""
	conflict=""
	note=""
	warning=false
	reset_pending=false
	trial=false

func valid(id,code):
	if code<0:
		if code in [-MOUSE_BUTTON_LEFT,-MOUSE_BUTTON_RIGHT] and id in ["rotate","bag","map","laugh"]:return false
		return SPECIAL.has(code)
	if code in [0,KEY_ESCAPE,KEY_F1,KEY_F11,KEY_META,KEY_UNKNOWN]:return false
	if not ((code>=32 and code<=126) or (code>=KEY_ESCAPE and code<=KEY_KP_9)):return false
	return OS.get_keycode_string(code)!=""

func restore(saved):
	keys=DEFAULTS.duplicate()
	if saved is Dictionary:
		var candidate=DEFAULTS.duplicate()
		var seen={}
		for id in candidate:
			var code=saved.get(id,DEFAULTS[id])
			if not saved.has(id) and seen.has(int(code)):
				for alt in [KEY_1,KEY_3,KEY_4,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_B,KEY_N,KEY_H,KEY_J,KEY_K,KEY_L,KEY_U,KEY_I,KEY_O,KEY_P,KEY_T,KEY_Y,KEY_Z,KEY_C,KEY_V,KEY_X,KEY_A,KEY_S,KEY_D]:
					if not seen.has(alt):
						code=alt
						break
			if not (code is int or code is float) or not valid(id,int(code)) or seen.has(int(code)):
				candidate=DEFAULTS.duplicate()
				break
			candidate[id]=int(code)
			seen[int(code)]=true
		keys=candidate
	rebuild()

func key_text(code):
	if SPECIAL.has(code):return SPECIAL[code]
	return OS.get_keycode_string(code).replace("Kp ","小键盘 ").replace("Kp","小键盘 ")

func label(id):
	return key_text(keys[id])

func count_changed():
	var n=0
	for id in keys:
		if keys[id]!=DEFAULTS[id]:n+=1
	return n

func button(ev):
	if ev is InputEventKey:return ev.physical_keycode if ev.physical_keycode else ev.keycode
	if ev is InputEventMouseButton:return -int(ev.button_index)
	return 0

func propose(code):
	var other=reverse.get(code,"")
	warning=true
	if not valid(capture,code) or (other!="" and not valid(other,keys[capture])):
		if code in [-1,-2] or keys[capture] in [-1,-2]:
			note="背包、地图、旋转和大笑需要保留左右键给界面。请换一个键。"
		else:note="这个键不可用，请换一个键。"
		return false
	warning=false
	if other==capture:
		leave()
		return false
	if other!="":
		conflict=other
		note=""
		return false
	var id=capture
	keys[id]=code
	leave()
	rebuild()
	note=NAMES[id]+"  →  "+label(id)
	return true

func confirm():
	if reset_pending:
		keys=DEFAULTS.duplicate()
		leave()
		note="已恢复默认键位"
	elif capture!="" and conflict!="":
		var previous=keys[capture]
		keys[capture]=keys[conflict]
		keys[conflict]=previous
		leave()
		note="已交换两个按键"
	else:return false
	rebuild()
	return true
