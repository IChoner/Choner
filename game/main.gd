extends "res://inventory.gd"

const FROG=preload("res://frog.gd")
const NICK=["你","桃汽","葡萄糖","青柠","小蓝","棉花糖","芋泥","阿栗","蓝莓","布丁","元宝","小满"]
const GEAR=preload("res://gear.gd")
const PATROLS=[
	[Vector3(-20,0,-31),Vector3(-3,0,-33),Vector3(16,0,-29),Vector3(9,0,-16)],
	[Vector3(-29,0,30),Vector3(-8,0,34),Vector3(9,0,23),Vector3(-15,0,14)],
	[Vector3(40,0,-26),Vector3(35,0,-8),Vector3(54,0,-20),Vector3(32,0,-32)],
	[Vector3(21,0,13),Vector3(18,0,-16),Vector3(38,0,-14),Vector3(32,0,16)],
	[Vector3(-18,0,13),Vector3(-18,0,-16),Vector3(-39,0,-23),Vector3(-36,0,14)],
	[Vector3(49,0,7),Vector3(54,0,30),Vector3(37,0,29),Vector3(28,0,5)]]
var gear
var handheld
var guns={}
var tracer_lib={}
var rise=0.0
var grounded=true
var coyote=0.0
var jump_queued=0.0
var cushion=0.0
var focus_blend=0.0
const WHEEL_HOLD=.16
const WHEEL_LABEL=["急救包","维修包","憋笑药","清洁汽水"]
var wheel_held=false
var wheel_time=0.
var wheel_vector=Vector2.ZERO
var wheel_slot=-1
var sky_colors=[]
var daylight
var lobby
var field
var city
var props
var cam
var sun
var bg
var grid=AStarGrid2D.new()
var units=[]
var pickups=[]
var shots=[]
var fogs=[]
var flecks=[]
var spark_batch
var visual_rng=RandomNumberGenerator.new()
const MAX_SPARKS=180
var zones=[]
var pitch=-0.18
var yaw=-PI/2
var shoulder=1
var stance=0
var low=0.
var flat=0.
var lean=0.
var lean_speed=0.
var shoulder_mix=1.
var duck_blend=0.
var prone_blend=0.
var drift=Vector3.ZERO
var slide_pose=0.
var hand_lift=1.
var storm
var relay
var bearings=[]
var raid_shots=0
var last_wound=""
var harm_taken=0
var raid_hits=0
var melee_ids={}
var melee_hits=0
var raid_harm=0
var footprints=PackedVector2Array()
var incidents=[]
var path_time=PackedFloat32Array()
var history_rooms=[]
var travel_m=0.
var recap_cursor=0.
var recap_play=false
var recap_page=0
var last_recap=0.
var record_scans=0
var floor_last=-1
var peek=0.
var slide=0.
var slide_cool=0.
var momentum=Vector3.ZERO
var running=false
var tapped=false
var mag=0
var reloading=0.
var punch=0.
var weapon=preload("res://ballistics.gd").new()
var confirmation=""
var confirm_left=0.
var marks=[]
var duel=preload("res://duel.gd").new()
var volley=0
var volley_cd=0.
var spring=4.0
var look=Vector3.RIGHT
var near_item=null
var feedback=0.0
var hurt=0.0
var dragging=false
var aimed=false
var pin=null
var stare=0.0
var preview_time=-1.0
var initial=0.0
var dist_step=0.0
var vault
var space
var boundary=[]
var walk_rects=[]
var sectors={}
var all_blocks=[]
var history_lab=0
var map_blocks=[]
const STRIDE_LIMIT=1.25
const AREA=5.
var leaving=false
var gate_ticks=0
var sound_mark=[]
const Cover=preload("res://cover.gd")
const Acoustics=preload("res://acoustics.gd")
var impact_kind=""
var rng=RandomNumberGenerator.new()

func _ready():
	testing=OS.has_feature("editor") and OS.get_environment("FROG_TEST_DIR")!=""
	mobile=OS.has_feature("android") or (testing and OS.get_environment("FROG_TOUCH_TEST")=="1")
	if mobile:
		first_person=true
		Input.emulate_mouse_from_touch=false
		get_tree().quit_on_go_back=false
	rng.seed=115 if testing else Time.get_ticks_usec()
	get_tree().auto_accept_quit=false
	var win=get_window()
	win.gui_embed_subwindows=true
	if not mobile:win.min_size=Vector2i(960,540)
	var dims_px=DisplayServer.screen_get_usable_rect(win.current_screen)
	if not mobile and dims_px.size.x>0 and (win.size.x>dims_px.size.x or win.size.y+45>dims_px.size.y):
		win.size=Vector2i(Vector2(1600,900)*minf(dims_px.size.x/1680.0,dims_px.size.y/980.0))
		win.move_to_center()
	init_profile()
	font=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC","DengXian"])
	bold=SystemFont.new()
	bold.font_names=font.font_names
	bold.font_weight=700
	if mobile:
		var base_face=load("res://zh.ttf")
		font=FontVariation.new()
		font.base_font=base_face
		font.variation_opentype={0x77676874:500}
		bold=FontVariation.new()
		bold.base_font=base_face
		bold.variation_opentype={0x77676874:770}
	sfx=preload("res://sfx.gd").new()
	add_child(sfx)
	update_options()
	var world=WorldEnvironment.new()
	bg=Environment.new()
	bg.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	var material=ProceduralSkyMaterial.new()
	material.sky_top_color=Color("4497d4")
	material.sky_horizon_color=Color("d8edf5")
	material.sky_curve=0.23
	material.ground_horizon_color=Color("cbeaf2")
	material.ground_bottom_color=Color("92aeb9")
	daylight=material
	sky.sky_material=material
	bg.sky=sky
	bg.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	bg.ambient_light_color=Color("eef8ff")
	bg.ambient_light_energy=0.26
	bg.ambient_light_sky_contribution=0.0
	bg.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	bg.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	bg.tonemap_exposure=1.0
	bg.tonemap_white=3.1
	world.environment=bg
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-37,0)
	sun.light_color=Color("fff4df")
	sun.light_energy=0.225
	sun.shadow_enabled=not mobile or settings[6]>0
	sun.shadow_blur=1.7
	sun.directional_shadow_max_distance=12
	add_child(sun)
	lobby=preload("res://atrium.gd").new()
	add_child(lobby)
	lobby.build(FROG.new())
	lobby.hero.wear(armor)
	var layer=CanvasLayer.new()
	add_child(layer)
	ui=preload("res://display.gd").new()
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.g=self
	if mobile:
		ui.hud_font=bold
		ui.title_font=bold
	sky_colors=[material.sky_top_color,material.sky_horizon_color]
	sfx.music("menu")
	Engine.max_fps=touch.fps if mobile else 120

func update_options():
	sfx.set_levels(settings[0],settings[1],settings[2])
	if mobile:
		Engine.max_fps=touch.fps
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_scale=.84 if settings[6]>0 else .67
		if sun!=null:sun.shadow_enabled=settings[6]>0
	elif not testing:
		get_window().mode=Window.MODE_FULLSCREEN if settings[6]>0 else Window.MODE_WINDOWED

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and mobile:
		if leaving or screen=="loading" or duel.state in ["loaded","load","recover"]:return
		if touch.keyboard:touch.key_action(self,"kb:cancel")
		elif wheel_held:close_wheel()
		elif casting>=0:cancel_aid()
		else:escape()
		return
	if what==NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and mobile and not leaving:
		touch.clear_play(self)
		if screen in ["base","field","result"]:save_profile(screen=="field")
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		if screen=="field" and not leaving:
			if duel.state=="loaded":
				duel.lost("取消连接")
				shutdown()
			else:panel("exitmatch")
		else:
			shutdown()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not testing:
		if mobile:touch.clear_play(self)
		if duel.state=="recover":return
		cancel_drag()
		if overlay=="bindings":controls.leave()
		if screen=="field" and overlay in ["","bag","map","loot","keypad"]:
			panel("pause")
		dragging=false

func shutdown():
	if leaving:return
	leaving=true
	sfx.silence()
	save_profile(screen=="field")
	await get_tree().create_timer(0.17).timeout
	get_tree().quit()

var name_input:LineEdit
var filter_grade=-1
var filter_type=-1
var filter_name=""
var draft_grade=-1
var draft_type=-1
var idle_grid=0.
var idle_refresh=0.

func match_filter(id):
	if filter_grade>=0 and ITEMS[id][4]!=filter_grade:return false
	if filter_type>=0 and category(id)!=filter_type:return false
	return filter_name=="" or ITEMS[id][0].contains(filter_name)

func open_plans(i):
	plans.selected=i
	var p=plans.slots[i]
	plans.preview=plans.quote(self,p) if not p.is_empty() else {}
	notice=""
	panel("plans")

func edit_label(mode,value):
	draft_grade=filter_grade
	draft_type=filter_type
	panel(mode)
	name_input=LineEdit.new()
	name_input.max_length=10
	name_input.text=value
	name_input.placeholder_text="输入物品名称" if mode=="filter" else "输入方案名称"
	name_input.position=Vector2(536,304)
	name_input.size=Vector2(528,54)
	name_input.add_theme_font_override("font",bold)
	name_input.add_theme_font_size_override("font_size",22)
	name_input.add_theme_color_override("font_color",Color("103940"))
	name_input.add_theme_color_override("caret_color",Color("00766e"))
	name_input.add_theme_color_override("font_placeholder_color",Color("4d7079"))
	name_input.context_menu_enabled=false
	var style=StyleBoxFlat.new()
	style.bg_color=Color("ffffff")
	style.set_corner_radius_all(14)
	style.content_margin_left=16
	for k in ["normal","focus"]:name_input.add_theme_stylebox_override(k,style)
	ui.add_child(name_input)
	name_input.text_submitted.connect(func(_s):act("label_ok"))
	name_input.grab_focus()
	name_input.select_all()

func panel(s):
	idle_grid=0.
	if is_instance_valid(name_input):
		name_input.hide()
		name_input.queue_free()
		name_input=null
		if mobile and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):DisplayServer.virtual_keyboard_hide()

	if mobile:touch.reset(self)
	if relay!=null:relay.cancel()
	close_wheel()
	market.stop()
	if s=="map":city.loft.page=city.loft.level(player.p.y)
	if s=="bindings":notice=""
	if s!="" and casting>=0:cancel_aid()
	if s in ["loot","bag"]:reloading=0.
	spares_view=false
	if s!="loot":
		duel.publish(true)
		search=null
		collect_all=false
		search_t=0
	overlay=s
	tapped=false
	peek=0.
	controls.leave()
	volley=0
	if screen=="field":clear_selection()
	dragging=false
	cancel_drag()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if (screen=="field" and s=="" and not testing and not mobile) else Input.MOUSE_MODE_VISIBLE
	ui.hot=""
	ui.buttons.clear()
	ui.grids.clear()
	ui.queue_redraw()

func stop_preview():
	if preview_time<0.:return
	preview_time=-1.
	sfx.stop_laugh()

func act(a):
	if a=="" or screen=="loading" or leaving:return
	sfx.play("click",0.54)
	var sub=a.get_slice(":",1)
	if a=="restore_plan" and screen=="result":
		go_home()
		act("tab:prep")
		open_plans(3)
	elif a.begins_with("plan:") and screen=="base" and tab=="prep" and int(sub) in range(4):
		open_plans(int(sub))
	elif a=="plan_write" and overlay=="plans" and plans.selected<3:
		var prev=plans.slots[plans.selected]
		edit_label("plan_name",prev.get("label",GUNS[gun_id][0]+" · "+LEVELS[difficulty]))
	elif a=="plan_apply" and overlay=="plans":plans.apply_plan(self)
	elif a=="label_ok" and is_instance_valid(name_input):
		var label=name_input.text.strip_edges()
		if overlay=="plan_name":
			if label=="":tell("请输入方案名称");return
			plans.slots[plans.selected]=plans.capture(self,label)
			save_profile()
			open_plans(plans.selected)
			tell("已保存 "+label)
		elif overlay=="filter":
			filter_name=label
			filter_grade=draft_grade
			filter_type=draft_type
			clear_selection()
			panel("")
	elif a=="filter" and in_grid() and screen=="base":edit_label("filter",filter_name)
	elif a=="filter_clear" and screen=="base":
		filter_type=-1
		filter_grade=-1
		filter_name=""
		panel("")
	elif a.begins_with("filter_grade:") and overlay=="filter":draft_grade=int(sub)
	elif a.begins_with("filter_type:") and overlay=="filter":draft_type=int(sub)
	elif a.begins_with("menu:") and overlay=="item_menu":
		panel("")
		if sub=="move":quick_store()
		elif sub=="lock":toggle_lock()
		elif sub in ["sell","use_stored","rotate"]:act(sub)
	elif a=="lock_item":toggle_lock()
	elif a=="duel" and screen=="base":
		stop_preview()
		duel.enter(self)
	elif a=="switch_map" and screen=="base" and overlay=="":
		preferred_map=1-map_id
		map_id=preferred_map
		save_profile()
	elif a=="layout" and mobile:touch.start_edit(self)
	elif a=="framerate" and mobile:
		touch.fps=30 if touch.fps==60 else 60
		update_options()
		save_profile(screen=="field")
	elif a=="mobile_ammo" and mobile and overlay=="lan" and duel.state=="idle":
		escape()
		act("tab:prep" if available_ammo()>0 else "store:3")
	elif a.begins_with("lan:") and overlay=="lan":
		duel.lobby(sub)
	elif overlay=="bindings" and a.begins_with("bind:"):
		controls.leave()
		if sub=="reset":controls.reset_pending=true
		elif sub=="trial":controls.trial=true
		elif sub in controls.keys:controls.capture=sub
		ui.buttons.clear()
		return
	elif overlay=="bindings" and a=="apply_keys":
		if controls.confirm():save_profile(screen=="field")
		ui.buttons.clear()
		return
	elif a.begins_with("tab:"):
		stop_preview()
		tab=sub
		filter_grade=-1
		filter_type=-1
		filter_name=""
		depot=0
		if tab in ["prep","shop"]:supply_tab=0
		if tab=="shop":shop_grade=grade if allows_ammo(difficulty,grade) else 1
		notice=""
		page=0
		shop_focus=kit
		gun_focus=gun_id
		clear_selection()
		panel("")
	elif a.begins_with("workshop:"):
		arm_slot=int(sub)
		act("store:4")
	elif a.begins_with("protection:"):
		arm_slot=int(sub)
		arm_level=maxi(1,armor[arm_slot][0])
	elif a.begins_with("grade:"):arm_level=clampi(int(sub),1,6)
	elif a=="wear" or a=="fix" or a.begins_with("stockaid:"):
		order(a.get_slice(":",0),int(sub))
	elif a=="spares" and overlay=="loot" and search!=null and search.known:
		spares_view=not spares_view
		clear_selection()
		cancel_drag()
	elif a.begins_with("recover:"):
		if recover_slot(int(sub)):
			player.body.wear(armor,kit)
			player.pack=kit
			if sub=="2":
				for c in pickups:
					if c.kind=="bag" and c.items.is_empty() and not Outfit.available(c,kit):
						c.used=true
						c.model.visible=false
	elif a.begins_with("keybuy:"):trade_key(int(sub),true)
	elif a.begins_with("keysell:"):trade_key(int(sub),false)
	elif a.begins_with("digit:"):market.keypad(self,sub)
	elif a.begins_with("special:") and overlay=="map":
		var i=int(sub)
		pin=market.points[i] if i<4 else (market.clues[i-4].p if i<7 else storm.doors[4])
	elif a=="gallery_page":gallery_page=(gallery_page+1)%(GALLERY.size()-1)
	elif a.begins_with("gallery:"):gallery_page=clampi(int(sub),0,GALLERY.size()-2)
	elif a=="equip_armor" or a.begins_with("stow:"):
		var changed_gear=equip_armor() if a=="equip_armor" else stow_armor(int(sub))
		if changed_gear and screen=="field":player.body.wear(armor,kit)
	elif a=="equip_trophy":equip_trophy()
	elif a=="value_sort":
		value_sort=true
		tidy_bin("stash")
	elif a.begins_with("offer:") and tab=="shop" and shop_mode==5:
		bid_index=int(sub)
		panel("offer")
	elif a=="accept_offer" and overlay=="offer":
		sell_bid(bid_index)
		panel("")
	elif a.begins_with("store:"):
		shop_mode=int(sub)
		if shop_mode==4:arm_level=maxi(armor[arm_slot][0],1)
		act("tab:shop")
	elif a.begins_with("focus:"):focus=int(sub)
	elif a.begins_with("shop:"):shop_focus=int(sub)
	elif a.begins_with("gun:"):gun_focus=int(sub)
	elif a.begins_with("mode:"):
		shop_mode=int(sub)
		if shop_mode==4:arm_level=maxi(armor[arm_slot][0],1)
	elif a.begins_with("difficulty:"):
		difficulty=clampi(int(sub),0,3)
		save_profile()
	elif a.begins_with("set:"):
		var idx=int(sub)
		if idx<4:settings[idx]=snappedf(clampf(settings[idx]+float(a.get_slice(":",2)),0.0,1.0),0.05)
		else:settings[idx]=1-int(settings[idx])
		update_options()
		save_profile(screen=="field")
	elif a.begins_with("open:"):panel(sub)
	elif a=="close":escape()
	elif a=="resume":panel("")
	elif a=="route":
		exit_at=1-exit_at
		save_profile()
	elif a.begins_with("submit:"):
		var id=int(sub)
		if tab!="gallery" or id not in tier_pool[5] or museum[id]!=0:return
		for o in stash:
			if o.id==id:
				select_bin="stash"
				select_uid=o.uid
				panel("keep")
				break
	elif a.begins_with("track:"):track=int(sub)
	elif a.begins_with("reward:"):claim_task(int(sub))
	elif a=="level_bonus" and screen=="base" and player_level()>bonus_level:
		var extra=30*(player_level()-bonus_level)
		bonus_level=player_level()
		ammo_resale[str(AMMO)]=round_value(AMMO)+ammo_cost(extra,1)*4/5
		reserve+=extra
		save_profile()
		tell("等级补给  ·  获得 %d 发子弹"%extra)
		sfx.play("coin")
	elif a=="claim_pass":claim_pass()
	elif a.begins_with("supply_tab:"):supply_tab=clampi(int(sub),0,1)
	elif a=="qty:0" and tab=="prep" and carried(0)==0:panel("rounds")
	elif a.begins_with("qty:") and screen=="base" and int(sub) in range(13):
		edit_stack(int(sub),tab=="shop",shop_grade if tab=="shop" else grade)
	elif a.begins_with("num:") and overlay in ["quantity","sale_amount"]:quantity_key(sub)
	elif a.begins_with("extra:"):extra_buy(int(sub))
	elif a.begins_with("cal:") and screen=="base":
		if not allows_ammo(difficulty,int(sub)):tell(ammo_rule(difficulty));return
		shop_grade=int(sub)
	elif a.begins_with("ammo:") and int(sub) in range(3):
		var deal=PACKS[int(sub)]
		purchase_stack(0,deal[0],deal[1]*FACTOR[shop_grade-1],shop_grade)
	elif a=="grant" and screen=="base" and coins<4500 and reserve==0:
		coins=4500
		shop_grade=1
		save_profile()
		tell("已补足 4,500 蛙币，可购买 30 发")
	elif a=="recommended":act("tab:prep")
	elif a.begins_with("depot:") and int(sub) in range(6):
		if overlay=="batch" and int(sub)>0 and not box_level[int(sub)]:return
		clear_selection()
		depot=int(sub)
	elif a.begins_with("sendbox:"):move_to_store(int(sub))
	elif a=="buy_box":
		buy_box()
		panel("")
	elif a in ["rig_shop","pack_shop"]:rig_shop=a=="rig_shop"
	elif a.begins_with("rig_focus:"):rig_focus=clampi(int(sub),1,6)
	elif a=="buy_rig":purchase_item(RIG+rig_focus-1,RIG_COST[rig_focus-1])
	elif a.begins_with("slot:") and int(sub) in range(5):unequip(int(sub))
	elif a=="use_stored":use_stored()
	elif a=="auto_stack":panel("rounds")
	elif a.begins_with("round:") and overlay=="rounds":
		var lv=int(sub)
		if allows_ammo(difficulty,lv) and available_ammo(lv)>0:edit_stack(0,false,lv)
		elif allows_ammo(difficulty,lv):
			act("store:3")
			shop_grade=lv
	elif a=="deploy" and tab=="prep":start_game()
	elif a=="preview" and screen=="base" and tab=="home":
		if preview_time>=0.:stop_preview()
		else:
			preview_time=0.
			lobby.ang=0.
			sfx.stop_laugh()
			sfx.play("laugh_full")
	elif a=="start":act("tab:prep")
	elif a=="end":finish(false,"提前退场")
	elif a=="base":go_home()
	elif a=="to_stock":
		go_home()
		act("tab:stock")
	elif a=="exitmatch":
		finish(false,"提前退场")
		shutdown()
	elif a=="quit":shutdown()
	elif a=="drop":
		var b=current_object()
		if b!=null and select_bin=="bag":
			bag.remove_at(Grid.find_uid(bag,b.uid))
			add_drop(player.p,[b],true)
			clear_selection()
			tell("已放到脚边",1.4)
	elif a=="rotate":rotate_item()
	elif a.begins_with("quick:"):quick_move(select_bin,select_uid,sub)
	elif a.begins_with("tidy:"):tidy_bin(sub)
	elif a=="protect":protect_best()
	elif a in ["batch","sale_all_here"] and screen=="base" and tab in ["stock","prep"] and overlay=="":
		sale_start()
		clear_selection()
		notice=""
		if a=="sale_all_here":sale_select_all()
		panel("batch")
	elif a=="sell" and screen=="base" and overlay=="" and select_bin=="stash":
		var obj=current_object()
		if obj==null:return
		sale_start(true)
		sale_toggle(obj.uid)
		if obj.id>=AMMO:edit_sale_count()
		else:review_sale()
	elif a.begins_with("sellpending:") and overlay=="overflow":
		var idx=int(sub)
		if idx not in range(pending.size()):return
		sale_start(true)
		sale_from_pending=true
		sale_focus=-idx-1
		sale_picks[sale_focus]=[-1,pending[idx],sale_count(pending[idx])]
		if pending[idx]>=AMMO:edit_sale_count()
		else:review_sale()
	elif a.begins_with("pick_sale:") and overlay=="batch":sale_toggle(int(sub))
	elif a=="sale_all" and overlay=="batch":sale_select_all()
	elif a=="sale_none" and overlay=="batch":sale_start()
	elif a=="sale_amount" and overlay=="batch":edit_sale_count()
	elif a=="sale_confirm" and overlay=="batch":review_sale()
	elif a=="sale_commit" and overlay=="sale_review":sell_batch()
	elif a=="sale_back" and overlay in ["batch","sale_amount","sale_review"]:escape()
	elif a=="take":take_contents()
	elif a=="pg":
		page=1-page
		focus=-1
	elif a.begins_with("overflow:"):
		overflow_page=clampi(overflow_page+int(sub),0,maxi(0,ceili(pending.size()/6.0)-1))
	elif a=="recap" and screen=="result":
		recap_cursor=last_recap
		recap_page=maxi(0,int((incidents.size()-1)/6))
		recap_play=false
		panel("recap")
	elif a=="movie" and overlay=="recap":
		if recap_cursor>=last_recap-.01:recap_cursor=0.
		recap_play=not recap_play
	elif a=="seek" and overlay=="recap":
		recap_play=false
		recap_cursor=clampf((pointer.x-225.)/718.,0.,1.)*last_recap
		show_incident()
	elif a.begins_with("incident:") and overlay=="recap":
		recap_play=false
		recap_cursor=incidents[int(sub)][0]
	elif a.begins_with("recappage:") and overlay=="recap":
		recap_play=false
		recap_page=clampi(recap_page+int(sub),0,int((incidents.size()-1)/6))
		recap_cursor=incidents[recap_page*6][0]
	elif a=="trail" and overlay=="map":
		relay.toggle()
	elif a.begins_with("campuslist:") and overlay=="map" and map_id:
		city.list_page=maxi(0,city.list_page+int(sub))
	elif a.begins_with("floor:") and overlay=="map":
		city.loft.page=int(sub)
		if map_id:city.list_page=0
	elif a.begins_with("upstairs:") and overlay=="map":
		var list=city.loft.deck_bins if city.loft.page==1 else city.loft.roof_bins
		pin=list[int(sub)].p
	elif a=="signal" and overlay=="map":
		if city.loft.unlocked():pin=storm.doors[1]
		elif city.loft.fragments<2:
			for b in city.loft.roof_bins:
				if b.kind=="pc" and not b.credited:
					pin=b.p
					break
		else:pin=Vector3(44.,4.5,0.)
		city.loft.page=city.loft.level(pin.y)
	elif a=="sky" and overlay=="map":
		var east=1. if player.p.z>0 else -1.
		pin=Vector3(44.,4.5,0.) if city.loft.page==1 else Vector3(41.,9.,16.*east)
		tell("已规划跨层路线  ·  从楼后外梯通行",2.)
	elif a.begins_with("abyss:") and overlay=="map" and map_id:
		pin=GATES[2] if sub=="heli" else (city.BACK if city.in_cell(player.p) else (city.LOCK if city.authorized else city.BIOS))
		city.loft.page=city.loft.level(pin.y)
	elif a=="mark_exit" and overlay=="map":
		pin=GATES[exit_at]
		tell("已标记  ·  "+ZNAMES[exit_at],1.5)
	elif a.begins_with("visit:") and overlay=="map":
		var district=city.districts[int(sub)]
		var best=INF
		if map_id:
			pin=district.doors[0]
			if district.doors.size()>1 and player.p.distance_to(district.doors[1])<player.p.distance_to(pin):pin=district.doors[1]
			if city.in_cell(pin) and not city.in_cell(player.p):pin=city.LOCK if city.authorized else city.BIOS
			city.loft.page=city.loft.level(pin.y)
			return
		for door in district.doors:
			var trail=city.loft.path(self,player.p,door)
			if trail.size()>0 and trail.size()<best:
				best=trail.size()
				pin=door
		if best<INF:tell("已标记  ·  "+district.spec[1]+"入口",1.5)
	elif a.begins_with("locate:") and overlay=="map":
		pin=storm.doors[int(sub)]
		tell("已标记  ·  "+ROOMS[int(sub)][0])
	elif a=="pin":
		pin=Vector3(clampf((pointer.x-702)/6.0,-58,58),0,clampf((pointer.y-464)/6.0,-46,46))
		if map_id:
			var chosen_floor=city.loft.page
			var level_=[0.,5.,10.,0.,-5.,-10.][chosen_floor]
			pin=Vector3(clampf((pointer.x-702)/2.55,-102,105),level_,clampf((pointer.y-464)/2.55,-96,96))
			pin=city.loft.marker_at(pin)
		elif city.loft.page in [1,2]:
			var height=4.5*city.loft.page
			var floor_=city.loft.surface(pin.x,pin.z,height)
			if floor_>0:pin.y=floor_
		tell("已标记  ·  长按地图清除" if mobile else "已标记  ·  右键清除")
	elif a in ["keep","buy","buygun","expand","expandsafe","claim"]:
		trade(a)
		if overlay!="overflow" or pending.is_empty():panel("")
	if map_id and overlay=="map" and pin!=null and (a=="mark_exit" or a.begins_with("special:") or a.begins_with("locate:")):city.loft.page=city.loft.level(pin.y)
	if screen=="base":refresh_model()
	ui.queue_redraw()

func quantity_key(k):
	var n=int(qty_input)
	if overlay=="sale_amount":
		if not sale_picks.has(sale_focus):return
		var row=sale_picks[sale_focus]
		var available=sale_count(row[1])
		if k=="ok":
			if n<1 or n>available:tell("请选择 1 至 %d 件"%available);return
			row[2]=n
			if sale_single:review_sale()
			else:panel("batch")
			return
		if k=="all":qty_input=str(available);qty_replace=true;ui.queue_redraw();return
	if k=="ok":
		if qty_buy:
			if n<=0:tell("请输入购买数量");return
			var cost=ammo_cost(n,qty_grade) if qty_slot==0 else n*unit_cost(qty_slot)
			if purchase_stack(qty_slot,n,cost,qty_grade):panel("")
		elif set_carried(qty_slot,n):panel("")
		return
	if k=="all":n=edit_total(qty_slot)
	elif k=="clear":n=0
	elif k=="del":n=int(qty_input.left(-1))
	elif k.begins_with("+") or k.begins_with("-"):n=maxi(0,n+int(k))
	elif k.is_valid_int():n=int(k) if qty_replace else n*10+int(k)
	else:return
	# Keep the most expensive purchase representable in signed integer currency.
	if n>9223372036854775807/26000:tell("数额过大");return
	qty_input=str(n)
	qty_replace=false
	ui.queue_redraw()

func escape():
	if overlay=="plan_name":
		open_plans(plans.selected)
		return
	if overlay=="lan":
		duel.close()
		duel.secret=""
		duel.address=""
	if not drag.is_empty():cancel_drag()
	if overlay in ["sale_amount","sale_review"]:
		if sale_single:
			if overlay=="sale_review" and sale_picks.has(sale_focus) and sale_picks[sale_focus][1]>=AMMO:edit_sale_count()
			else:sale_cancel()
		else:panel("batch")
	elif overlay=="batch":sale_cancel()
	elif overlay in ["license","bindings","layout"]:panel("options")
	elif overlay in ["help","options","forfeit","exitmatch","contracts"] and screen=="field":panel("pause")
	elif overlay!="":panel("")
	elif screen=="base" and tab!="home":act("tab:home")
	elif screen=="field":panel("pause")
	elif screen=="result":go_home()
	elif screen=="base":panel("quit")

func wheel_open():
	return wheel_held and wheel_time>=WHEEL_HOLD

func wheel_count(i):
	if i<2:return aid[i]
	return storm.pills if i==2 else heals

func wheel_block(i):
	if wheel_count(i)<=0:return "已用完" if i>=2 else "未携带"
	if i<2 and (not grounded or slide>0. or running or player.laugh>1.37):return "请先站稳"
	if i==1:
		if not armor[0][0] and not armor[1][0]:return "未穿防具"
		if not Outfit.repair_price(0,armor[0]) and not Outfit.repair_price(1,armor[1]):return "耐久已满"
	if i==2 and storm.quiet>0.:return "生效中 %d 秒"%ceili(storm.quiet)
	if i==3 and player.recover>0.:return "冷却 %.1f 秒"%player.recover
	if i in [0,3] and not player.damage:return "护盾已满"
	return ""

func close_wheel(use=false):
	if not wheel_held:return
	var i=wheel_slot if wheel_open() and use and screen=="field" and overlay=="" else -1
	wheel_held=false
	wheel_time=0.
	wheel_vector=Vector2.ZERO
	wheel_slot=-1
	tapped=false
	controls.down.erase("fire")
	if i<0:return
	var reason=wheel_block(i)
	if reason!="":
		tell(WHEEL_LABEL[i]+"  ·  "+reason,1.25)
		return
	match i:
		0,1:start_aid(i)
		2:storm.hush()
		3:use_heal()

func wheel_motion(delta):
	wheel_vector=(wheel_vector+delta).limit_length(118.)
	if not wheel_open():return
	var r=wheel_vector.length()
	var prev=wheel_slot
	if r<14.:wheel_slot=-1
	elif r>=21.:
		# Keep the previous selection along the diagonal until the cursor crosses it.
		var angle=wheel_vector.angle()+PI*.5
		if prev<0 or absf(angle_difference(prev*PI*.5,angle))>PI*.27:
			wheel_slot=posmod(roundi(angle/(PI*.5)),4)
	if wheel_slot>=0 and prev!=wheel_slot:sfx.play("hover",.32)

func binding_event(ev,code):
	var c=controls
	if code==KEY_ESCAPE and ev.pressed:
		if c.trial or c.capture!="" or c.reset_pending:c.leave()
		else:escape()
		ui.buttons.clear()
		return true
	if c.trial:
		if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and ui.at(ev.position)=="bind:cancel":return false
		var id=c.reverse.get(code,"")
		if ev.pressed:
			if id!="":c.down[id]=true
			c.note=c.key_text(code)+"   ·   "+c.NAMES.get(id,"未绑定")
		else:c.down.erase(id)
		return true
	if c.reset_pending or c.conflict!="":
		if code==KEY_ENTER and ev.pressed:act("apply_keys")
		return not (ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT)
	if c.capture!="":
		if ev.pressed:
			if c.propose(code):
				sfx.play("pick",.55)
				save_profile(screen=="field")
			ui.buttons.clear()
		return true
	return false

func field_button(id,pressed):
	if id=="":return
	if not pressed:
		if id=="toss" and controls.down.has("toss") and overlay=="":tactics.use(self)
		controls.down.erase(id)
		if id=="wheel":close_wheel(true)
		if id=="use":
			relay.cancel()
			market.stop()
	elif not wheel_held or id not in ["fire","aim","use","laugh","smoke","view","shoulder","mark","switch","cycle","toss"]:
		controls.down[id]=true
	else:return
	if id in ["lean_l","lean_r"]:
		peek=float(int(controls.down.has("lean_r"))-int(controls.down.has("lean_l")))
	if not pressed:return
	if relay.tuning and id in ["fire","jump","prone","crouch","smoke","sprint","wheel","laugh"]:relay.cancel()
	if casting>=0 and id in ["smoke","jump","crouch","prone","laugh","sprint"]:cancel_aid()
	match id:
		"wheel":
			if casting>=0:cancel_aid()
			elif not wheel_held:
				wheel_held=true
				controls.down.erase("fire")
				tapped=false
				volley=0
		"rotate":reload_gun()
		"fire":tapped=true
		"crouch":pose(1)
		"prone":pose(2)
		"shoulder":shoulder=-shoulder
		"view":switch_view()
		"sprint":
			if slide<=0. and stance!=0:
				stance=0
				jump_queued=0.
		"jump":
			jump_queued=0. if stance==2 else .14
			stance=0
			slide=0.
		"laugh":laugh(player)
		"use":interact()
		"smoke":mist()
		"switch":tactics.change(self)
		"cycle":
			tactics.choose(tactics.pick+1)
			tell(tactics.NAMES[tactics.pick]+"  × "+str(tactics.counts[tactics.pick]) if tactics.counts[tactics.pick]>0 else "投掷袋为空，请在出发配装中装填",1.)
		"toss":tapped=false
		"mark":mark_sight()

func _input(ev):
	idle_grid=0.
	if ui==null or screen=="loading" or leaving or duel.state in ["load","loaded","recover"]:return
	if is_instance_valid(name_input):
		if ev is InputEventKey:
			if ev.pressed and ev.keycode==KEY_ESCAPE:escape()
			return
		if ev is InputEventMouse or ev is InputEventScreenTouch or ev is InputEventScreenDrag:
			if name_input.get_global_rect().has_point(ev.position):return
	if mobile:
		if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
			touch.handle(self,ev)
			return
		if ev is InputEventMouse and ev.device==InputEvent.DEVICE_ID_EMULATION:return
	var playing=screen=="field" and overlay==""
	if ev is InputEventMouseMotion:
		if overlay=="recap" and ev.button_mask&MOUSE_BUTTON_MASK_LEFT and absf(ev.position.y-757.)<35.:
			recap_play=false
			recap_cursor=clampf((ev.position.x-225.)/718.,0.,1.)*last_recap
			show_incident()
		if playing and wheel_held:
			wheel_motion(ev.screen_relative)
			return
		if playing and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return
		pointer=ev.position
		if dragging:lobby.ang-=ev.relative.x*0.009
		if playing:
			var sens=(0.00085+settings[3]*0.003)*(ZOOM[player.gun]/76. if aimed else 1.0)
			yaw-=ev.screen_relative.x*sens
			pitch=clampf(pitch-ev.screen_relative.y*sens,-1.30 if first_person else -1.02,1.24 if first_person else 0.75)
		else:
			ui.over(pointer)
			track_grid()
		return
	if ev is InputEventKey and ev.echo:return
	if not (ev is InputEventKey or ev is InputEventMouseButton):return
	var code=controls.button(ev)
	if overlay=="bindings" and binding_event(ev,code):return
	if ev is InputEventMouseButton and not playing and ev.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		pointer=ev.position
		if ev.button_index==MOUSE_BUTTON_LEFT and not ev.pressed:dragging=false
		if grab_grid(ev):return
		if ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
			var a=ui.at(pointer)
			if a=="" and (tab=="home" or (tab=="shop" and shop_mode==4)) and overlay=="" and screen=="base" and absf(pointer.x-800)<270:dragging=true
			else:act(a)
		if ev.pressed and ev.button_index==MOUSE_BUTTON_RIGHT and overlay=="map":pin=null
		return
	var id=controls.reverse.get(code,"")
	if not ev.pressed:
		if playing:field_button(id,false)
		return
	if overlay=="lan":
		if code==KEY_ESCAPE:escape()
		elif ev is InputEventKey:duel.type_address(code,ev)
		return
	if overlay in ["quantity","sale_amount"]:
		if code>=KEY_0 and code<=KEY_9:quantity_key(str(code-KEY_0))
		elif code>=KEY_KP_0 and code<=KEY_KP_9:quantity_key(str(code-KEY_KP_0))
		elif code in [KEY_ENTER,KEY_KP_ENTER]:quantity_key("ok")
		elif code==KEY_BACKSPACE:quantity_key("del")
		elif code==KEY_ESCAPE:escape()
		return
	if overlay=="keypad":
		if code>=KEY_0 and code<=KEY_9:market.keypad(self,str(code-KEY_0))
		elif code>=KEY_KP_0 and code<=KEY_KP_9:market.keypad(self,str(code-KEY_KP_0))
		elif code in [KEY_ENTER,KEY_KP_ENTER]:market.keypad(self,"enter")
		elif code==KEY_BACKSPACE:market.keypad(self,"del")
		elif code==KEY_ESCAPE:escape()
		ui.queue_redraw()
		return
	if code==KEY_ESCAPE:
		if playing and controls.down.has("toss"):controls.down.erase("toss")
		elif screen=="field" and market.held>=0:market.stop()
		elif screen=="field" and relay.tuning:relay.cancel()
		elif wheel_held:close_wheel()
		elif casting>=0:cancel_aid()
		else:escape()
		return
	if code==KEY_F11:
		act("set:6")
		return
	if code==KEY_F1 and screen!="result":
		panel("" if overlay=="help" else "help")
		return
	if in_grid() and id=="rotate":
		rotate_item()
		return
	if screen=="field":
		if id in ["bag","map"] and overlay in ["","bag","map"]:panel("" if overlay==id else id)
		elif playing:field_button(id,true)
	elif overlay=="" and id=="laugh" and screen=="base" and tab=="home":act("preview")
	elif overlay=="" and code in [KEY_ENTER,KEY_SPACE]:
		if screen=="result":go_home()
		elif screen=="base" and tab=="home":act("tab:prep")
		elif screen=="base" and tab=="prep":start_game()

func mark_sight():
	if storm.floor_id>=0:
		tell("回到地面后可标记位置",1.25)
		return
	var origin=cam.global_position
	var dir=-cam.global_basis.z
	var distance=150.
	if not map_id and dir.y<-.001:distance=clampf(-origin.y/dir.y,.1,distance)
	var end=origin+dir*distance
	var hit_info=ray(origin,end)
	if not hit_info.is_empty():end=hit_info.position
	elif end.y>.12:
		tell("对准地面或建筑即可标记",1.2)
		return
	var target=Vector3(clampf(end.x,-58.,58.),maxf(end.y,0.),clampf(end.z,-46.,46.))
	if map_id:target=end
	target.y=city.loft.snap_height(target)
	if pin!=null and absf(pin.y-target.y)<2. and Vector2(pin.x,pin.z).distance_to(Vector2(target.x,target.z))<2.0:
		pin=null
		tell("已清除标记",1.1)
	else:
		pin=target
		tell("已标记  ·  再次标记同一处可清除",1.35)
	sfx.play("tick",.6)

func go_home():
	sfx.stop_laugh()
	screen="base"
	tab="home"
	notice=""
	clear_selection()
	panel("")
	lobby.ang=0
	sfx.music("menu")

func start_game():
	if screen!="base":return
	if not pending.is_empty():
		act("tab:stock")
		panel("overflow")
		tell("先处理待入库的藏品，避免继续积压",2.2)
		return
	if not allows(difficulty,gun_id) or not unlocked[gun_id]:
		panel("restricted")
		return
	if not allows_ammo(difficulty,grade):
		act("tab:prep")
		panel("rounds")
		tell(ammo_rule(difficulty)+"，请选择弹种",2.6)
		return
	if rig_used()>rig+1:
		tell("胸挂空间不足，请调整配装")
		return
	if carried(0)<=0:
		act("tab:prep")
		tell("请先从仓库装入主枪弹",2.)
		return
	stop_preview()
	screen="loading"
	panel("")
	notice=""
	await get_tree().process_frame
	await get_tree().process_frame
	load_field()

func field_light():
	var tier=difficulty
	var sky=daylight
	sky.sky_top_color=Color(["5bc4ec","3f9cd9","916eba","172765"][tier])
	sky.sky_horizon_color=Color(["fff1cf","d7f4ff","ffc79f","579cae"][tier])
	if tier==3:
		var night=ShaderMaterial.new()
		night.shader=preload("res://polar.gdshader")
		bg.sky.sky_material=night
	else:bg.sky.sky_material=daylight
	sun.rotation_degrees=Vector3([-42,-58,-26,-39][tier],[-31,25,-64,27][tier],0)
	sun.light_energy=[.51,.59,.52,.32][tier]
	sun.light_color=Color(["fff0d9","fff9ee","ffbb87","bbbbff"][tier])
	sun.directional_shadow_max_distance=88
	bg.ambient_light_color=Color(["e2f1ff","d8eaff","ffddea","9ec9ff"][tier])
	bg.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	bg.ambient_light_energy=[.61,.59,.56,.52][tier]
	bg.fog_enabled=true
	bg.fog_light_color=Color(["cbe3f0","c2e4f8","ffac9c","696fc4"][tier])
	bg.fog_density=[.0019,.0016,.0023,.0029][tier]
	bg.fog_sky_affect=.12

func gun_model(idx):
	if not guns.has(idx):
		var g=gear.make_gun(idx)
		guns[idx]=g.mesh
		g.free()
	var inst=MeshInstance3D.new()
	inst.mesh=guns[idx]
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst

func view_model():
	handheld=Node3D.new()
	cam.add_child(handheld)
	weapon.view(self)
	gear.model=handheld
	gear.rod(Vector3(.16,-.31,.43),Vector3(.006,-.146,.033),.067,"ffdb47")
	gear.orb(.006,-.131,.038,.169,.173,.20,"895338")
	for j in 3:
		gear.orb(-.02,-.091-.031*j,-.023,.143,.047,.118,"965736")
	for child in handheld.get_children():
		if child is MeshInstance3D:child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	handheld.scale=Vector3.ONE*.63
	handheld.position=Vector3(.235,-.185,-.445)

func spawn(i,p,role):
	var model=FROG.new()
	field.add_child(model)
	model.setup(i%6)
	var u={"n":i,"body":model,"p":p,"speed":0.0,"dir":Vector3.RIGHT,"alive":true,"damage":0,"cd":0.0,"laugh":0.0,"recover":0.0,"arm":0.0,"cool":0.0,"ai":0.0,"aim":null,"target":null,"path":PackedVector3Array(),"step":0,"timer":0.0,"items":[],"ex":0.0,"exit":1 if p.z>=0 else 0,"flee":false,"stand":0.0,"last":p,"planned":0.0,"search":0.0,"threat":null,"ttl":0.0,"down":0.0}
	u.role=role
	u.guard=role=="巡卫"
	u.stride=0.
	u.foot=i%2
	u.sliding=false
	u.side_step=1. if i%2 else -1.
	u.shift_cd=0.
	u.shifting=false
	u.shift_path=PackedVector3Array()
	u.shift_edge=Vector3.INF
	u.shift_time=0.
	u.shift_wait=0.
	u.shift_from=p
	u.elite=role in ["台长","保镖"]
	u.max_hp={"台长":32,"保镖":14,"暴走":16}.get(role,10)
	u.size=1.5 if role=="台长" else 1.
	u.raging=false
	u.label=role if u.elite or role=="暴走" else NICK[i%NICK.size()]
	if map_id and u.elite:
		u.label="黑化奶蛙" if role=="台长" else "密库护卫"
		u.max_hp=(30+6*difficulty) if role=="台长" else 11+2*difficulty
	if u.guard:u.label="主楼巡卫" if map_id else "连廊巡卫"
	u.fuel=100 if u.elite else 36+12*difficulty
	u.packed=false
	u.patrol=false
	u.leave_at=[0.,94.,120.,360.,360.,40.,218.,158.,304.,244.,436.,510.][i%12]+rng.randf_range(-9.,12.)
	u.height=0.0
	u.gun=gun_id if i==0 else (4 if u.elite else rng.randi_range(difficulty,difficulty+1))
	if role=="对手":
		u.label="对手"
		u.gun=duel.opponent
		u.reload=false
	elif i>0 and not u.elite and rng.randf()<.36:
		u.gun=[[5],[5,6],[6,7],[7,8]][difficulty].pick_random() if not testing else [5,6,7,8][difficulty]
	if i>0 and role!="对手" and not u.elite and i%3==0:
		u.gun=[[9,10,11],[11,12,13,14],[13,14,15,16],[15,16,17,18,19]][difficulty].pick_random()
	u.original=u.gun
	u.blind=0.
	u.healing=0.
	u.grenade=i>0 and difficulty>0 and (i%3==0 or role=="猛攻")
	u.smoke=role in ["胆小","富豪"]
	u.med=2 if role in ["胆小","富豪"] else 1
	u.cover=null
	u.rest=0.
	u.fever=0.
	var rank=difficulty+int(i%3==1)+int(role=="富豪")
	u.armor=armor if i==0 else Outfit.generate(rank,u.elite,role=="台长")
	u.pack=kit if i==0 else (5 if role=="台长" else clampi(difficulty+int(role in ["富豪","保镖","暴走"]),1,4))
	if not u.elite:model.wear(u.armor,u.pack)
	if role=="富豪":put(u.items,56,Vector2i(5,4))
	if role=="暴走":
		for id in [43,45,choose_tier([21,23,47,58])]:put(u.items,id,Vector2i(5,4))
	if u.elite or role=="暴走":model.dress(role,map_id==1 and u.elite)
	model.scale=Vector3.ONE*u.size
	model.equip(gun_model(u.gun))
	model.position=p
	units.append(u)
	return u

func load_field():
	plans.slots[3]=plans.capture(self,"上局配装")
	plans.starting_coins=coins
	weapon=preload("res://ballistics.gd").new()
	ammo=mini(load_limit,available_ammo())
	issue_rounds(ammo)
	mag=mini(ammo,MAGS[gun_id])
	reloading=0.
	punch=0.
	focus_blend=0.
	confirm_left=0.
	marks.clear()
	lost_weapon=""
	field_safe=pass_left>0.
	field_report=""
	pass_tick=0.
	room_scans=0
	explored.clear()
	unhurt=true
	stance=0
	low=0.
	flat=0.
	lean=0.
	lean_speed=0.
	shoulder_mix=1.
	duck_blend=0.
	prone_blend=0.
	drift=Vector3.ZERO
	slide_pose=0.
	hand_lift=1.
	peek=0.
	slide=0.
	slide_cool=0.
	running=false
	volley=0
	tapped=false
	field=Node3D.new()
	add_child(field)
	city=preload("res://lab.gd").new() if map_id else preload("res://city.gd").new()
	props=preload("res://props.gd").new()
	field.add_child(props)
	field.add_child(city)
	city.setup(bold)
	lobby.visible=false
	gear=GEAR.new()
	field.add_child(gear)
	guns.clear()
	tracer_lib.clear()
	field_light()
	cam=Camera3D.new()
	cam.near=0.09
	cam.fov=66
	field.add_child(cam)
	cam.current=true
	space=field.get_world_3d().direct_space_state
	boundary=city.obstacles.duplicate()
	if map_id:
		map_blocks.clear()
		for bar in city.loft.bars:
			if bar[1]==0:map_blocks.append(bar[0])
	else:make_paths()
	dims=DIMS[kit]
	bag=[]
	safe_box=[]
	heals=1+mini(kit,3)
	mists=mini(kit,3)
	blocked=0
	treated=0
	gear_flash=0.
	hit_guard=0.
	casting=-1
	gear_note=""
	rise=0
	jump_queued=0
	grounded=true
	coyote=0
	cushion=0
	focus_blend=0
	last_loot=-1
	kills=0
	bounty=0
	time_left=720
	all_value=0
	shots=[]
	fogs=[]
	flecks=[]
	spark_batch=null
	visual_rng.seed=261
	pickups=[]
	zones=[]
	sound_mark=[]
	units=[]
	initial=0
	hurt=0
	feedback=0
	gold_taken=false
	near_item=null
	near_gate=-1
	player=null
	pin=null
	dist_step=0
	storm=preload("res://storm.gd").new()
	if duel.playing:
		spawn(0,SPAWN[0 if duel.host else 2],"你")
		spawn(1,SPAWN[2 if duel.host else 0],"对手")
		rng.seed=duel.match_seed
	for i in (0 if duel.playing else BOT_COUNT[difficulty]+1):
		var p=SPAWN[2-i] if exit_at==0 and i in [0,2] else SPAWN[i]
		spawn(i,p,"你" if i==0 else storm.NAMES[(i-1)%5])
	if difficulty>=2 and not duel.playing:
		for side in [-1,1]:
			var sentry=spawn(units.size(),(city.WATCHPOINTS[0 if side<0 else 3]) if map_id else Vector3(44,4.5,side*14.),"巡卫")
			sentry.side=side
			sentry.mate=sentry.n-side
			sentry.post=0 if side<0 else 3
			sentry.cd=1.2
			put(sentry.items,54,Vector2i(5,4))
	player=units[0]
	tactics=preload("res://tactics.gd").new()
	tactics.start(self)
	view_model()
	player.items=bag
	for p in city.loot_spots:stock_container(p,"case")
	for data in city.interiors:
		var c=stock_container(data[2],data[0])
		c.model.position=data[1]
		c.model.rotation.y=data[3]
		c.room=data[4]
		city.districts[c.room].bins.append(c)
		if map_id and c.p.y>0:
			c.upper=true
			if c.p.y>8:city.loft.roof_bins.append(c)
			else:city.loft.deck_bins.append(c)
	for data in city.loft.loot:
		var c=stock_container(data[1],data[0])
		c.model.position=data[2]
		c.model.rotation.y=data[3]
		c.room=city.room_at(c.p)
		c.upper=true
		if c.p.y<8.:city.loft.deck_bins.append(c)
		else:city.loft.roof_bins.append(c)
	vault=stock_container(city.DROP if map_id else Vector3.ZERO,"vault")
	for j in GATES.size():
		zones.append(zone(j))
	yaw=-PI/2 if exit_at==1 else PI/2
	if map_id:yaw=0. if exit_at==1 else 2.85
	player.body.rotation.y=yaw
	pitch=-.16
	spring=4.0
	shoulder=1
	look=Vector3.RIGHT
	gate_ticks=0
	aimed=false
	screen="field"
	storm.setup(self)
	relay=preload("res://relay.gd").new()
	relay.setup(self)
	market.setup(self)
	if duel.playing:
		storm.plan.clear()
		duel.synced()
	raid_shots=0
	last_wound=""
	harm_taken=0
	raid_hits=0
	melee_ids.clear()
	melee_hits=0
	raid_harm=0
	bearings.clear()
	incidents.clear()
	footprints=PackedVector2Array([Vector2(player.p.x,player.p.z)])
	path_time=PackedFloat32Array([0.])
	travel_m=0.
	record_scans=0
	floor_last=-1
	history_rooms=[]
	history_lab=map_id
	for place in city.districts:
		if not map_id or place.y==0:history_rooms.append([place.area,place.spec])
	log_raid("进入"+MAP_NAMES[map_id],0)
	save_profile(true)
	panel("")
	follow(1.0)
	sfx.music("field")


func finish(win,why,aborted=false):
	if screen!="field":return
	var net_match=duel.playing
	duel.ended(win)
	last_recap=maxf(.1,720.-time_left)
	log_raid(why,5)
	screen="result"
	relay.settle(win)
	market.reset()
	var remaining=tactics.settle(self,win)
	load_limit=tactics.clips[0][0] if win else 0
	side_limit=tactics.clips[1][0] if win else 0
	storm.close_event()
	storm=null
	panel("")
	victory=win
	if win:
		if not aborted and difficulty>=1 and not field_safe:pass_goals[2]=mini(2,pass_goals[2]+1)
	field_report="探索 %d 栋  ·  搜完 %d 处  ·  %s %d 发"%[explored.size(),room_scans,"带回" if win else "损失",remaining]
	if field_safe and pass_left<=0.:field_report+="   ·   九格到期"
	field_safe=false
	ammo=0
	mag=0
	reloading=0.
	marks.clear()
	final_title=why
	all_value=worth(bag)+worth(safe_box)
	reward=[]
	if win:
		for b in bag:reward.append(b.id)
	else:
		lose_gun()
		rig=1
		kit=0
		armor=Outfit.empty()
		aid=[0,0]
	casting=-1
	lobby.hero.wear(armor)
	gear_result="受伤 %d 格   ·   防具抵消 %d 格   ·   恢复 %d 格"%[harm_taken,blocked,treated]
	dims=DIMS[kit]
	result_protected=safe_box.size()
	for b in safe_box:reward.append(b.id)
	reward.sort_custom(func(a,b):return ITEMS[a][1]>ITEMS[b][1])
	for id in reward:deposit(id)
	bag=[]
	safe_box=[]
	bg.sky.sky_material=daylight
	bg.sky.sky_material.sky_top_color=sky_colors[0]
	bg.sky.sky_material.sky_horizon_color=sky_colors[1]
	guns.clear()
	tracer_lib.clear()
	final_money=worth(reward)
	if not aborted:
		settle_tasks(win)
		stats[0]+=1
		if win:stats[1]+=1
		stats[2]+=kills
		stats[3]=maxi(stats[3],final_money)
		market.gained=(120 if win else 0)+kills*25+mini(100,record_scans*5)
		xp+=market.gained
		market.refresh(self)
		plans.record(self,win)
	if net_match:
		map_id=preferred_map
		difficulty=duel.previous_tier
		exit_at=duel.old_route
		rng.randomize()
	save_profile()
	notice=""
	lobby.visible=true
	lobby.camera.current=true
	lobby.ang=0
	field.queue_free()
	spark_batch=null
	units.clear()
	pickups.clear()
	shots.clear()
	fogs.clear()
	flecks.clear()
	zones.clear()
	player=null
	vault=null
	near_item=null
	sun.rotation_degrees=Vector3(-48,-37,0)
	sun.light_energy=0.225
	bg.ambient_light_energy=0.26
	bg.ambient_light_sky_contribution=0.0
	bg.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	bg.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	bg.fog_enabled=false
	bg.ambient_light_color=Color("eef8ff")
	sun.light_color=Color("fff4df")
	sun.directional_shadow_max_distance=12
	sfx.music("menu")
	sfx.play("win" if win else "lose")
	sfx.stop_laugh()
	if win:sfx.play("laugh")
	stare=0.0

func zone(j):
	var node=Node3D.new()
	field.add_child(node)
	node.position=GATES[j]
	var mesh=TorusMesh.new()
	mesh.inner_radius=3.0
	mesh.outer_radius=3.17
	mesh.rings=72
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var circle=MeshInstance3D.new()
	node.add_child(circle)
	circle.mesh=mesh
	circle.material_override=m
	circle.position.y=0.07
	var beam=MeshInstance3D.new()
	var shell=CylinderMesh.new()
	shell.top_radius=3.06
	shell.bottom_radius=3.06
	shell.height=0.48
	shell.cap_top=false
	shell.cap_bottom=false
	beam.mesh=shell
	var b=m.duplicate()
	b.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	b.cull_mode=BaseMaterial3D.CULL_DISABLED
	beam.material_override=b
	node.add_child(beam)
	beam.position.y=0.24
	return [m,b,beam]

const VAULT_RED=[.20,.30,.40,.50]
const LOOT_TABLE={
	"film":[[0,2,3,4,26],[6,7],[13,14,15,30],[18,19],[41,42],[21,22,46]],
	"makeup":[[1,5,25],[7,9,10,51],[16,31],[20,38,39],[40,45,57],[22,47,59]],
	"cash":[[4,24,48],[10,28,29],[16,32,52],[17,54],[43,57],[46,59]],
	"audio":[[3,24,49],[8,9,27,50],[15,32,52],[18,20,37],[41,56],[21,58]],
	"cooler":[[5,24,25],[7,28],[31,34],[33,39],[40,44],[23,47]],
	"case":[[0,1,2,3,4,5,24,25,26],[6,7,8,9,10,11,27,28,29],[12,13,14,15,16,30,31,32,34,36],[17,18,19,20,33,35,37,38,39],[40,41,42,43,45],[21,22,47]],
	"locker":[[1,2,4,5,25,26,48],[7,9,10,27,51],[12,16,31,36],[17,20,38,39],[40,42,45,57],[22,47,59]],
	"pc":[[24,49],[11,28,50],[32,34,52,53],[37,54,55],[44,56],[23,58]],
	"server":[[24,48,49],[8,29,50],[14,32,52],[18,37,54,55],[43,44,56],[23,58]],
	"strong":[[4,48],[7,10],[13,16,52],[17,18,20,39],[41,43,44,45,57],[21,23,46,47,58,59]],
	"brief":[[2,3,4,26,48],[6,7,10,29,51],[13,14,15,30,52],[17,18,20,39],[41,42,45,57],[21,22,46,59]]}
func choose_tier(pool):
	return pool[rng.randi_range(0,pool.size()-1)]

func container_contents(p,kind):
	if not PREMIUM_GOLD.has(kind):
		var ordinary=[roll_item(p,kind)]
		if rng.randi_range(0,1)==1:ordinary.append(roll_item(p,kind))
		return ordinary
	var source="strong" if kind=="vault" else kind
	var goods=[roll_item(p,source)]
	if kind=="vault":
		goods.append(choose_tier((range(LAB_ID,115) if map_id else [21,22,23,46,47,58,59]) if rng.randf()<VAULT_RED[difficulty] else tier_pool[3]))
	else:goods.append(roll_item(p,source))
	# One independent diamond roll per premium container, separate from the gold slot.
	if rng.randi_range(0,999)<8:goods[1]=HEART
	goods.insert(rng.randi_range(0,2),choose_tier(PREMIUM_GOLD[kind]))
	return goods

func stock_container(p,kind):
	return add_case(p,kind,container_contents(p,kind))

func roll_item(p,kind="case"):
	var table=[
		[.372,.695,.89,.97,.994], [.25,.53,.805,.94,.985],
		[.15,.36,.67,.87,.966], [.07,.20,.48,.73,.928]][difficulty]
	var pick=rng.randf()
	if p.length()<23:pick=pow(pick,.72)
	var t=0
	while t<5 and pick>table[t]:t+=1
	# Halve each high tier even in the centre. Other modifiers affect lower tiers only.
	if t>=4 and rng.randf()<.5:t=2
	if t<3 and kind in ["server","strong","brief","audio"] and rng.randf()<(.55 if kind=="strong" else .26):t+=1
	if t>0 and t<4 and kind=="case" and rng.randf()<.33:t-=1
	if t==5 and map_id:
		var category={"cooler":0,"pc":1,"server":2,"locker":3,"audio":4,"cash":5,"brief":6,"case":7,"film":8,"makeup":5}
		if kind=="strong" or rng.randf()<.32:return rng.randi_range(LAB_ID,114)
		return LAB_ID+category.get(kind,0)*3+rng.randi_range(0,2)
	if t==5 and rng.randf()<.59:return choose_tier(preload("res://market.gd").REDS[kind])
	return choose_tier(LOOT_TABLE[kind][t])

func add_case(p,kind,contents,claimed=false,mounted=null):
	var obj=mounted
	if obj==null:
		obj=props.make(kind)
		field.add_child(obj)
		obj.position=p
		obj.rotation.y=rng.randf_range(-0.55,0.55)
	var items=[]
	var bounds=LOOT_SIZE
	var extra=[]
	for v in contents:
		var item=v.duplicate() if v is Dictionary else new_item(v)
		item.scan=-1.0 if claimed else 0.0
		item.pop=0.0
		if not Grid.auto_place(item,items,bounds):extra.append(item)
	var pick={"floor_id":storm.floor_id if p.y< -5 else -1,"p":p,"model":obj,"kind":kind,"items":items,"used":false,"opened":claimed,"credited":false,"known":claimed,"bounds":bounds,"lift":0.0}
	pickups.append(pick)
	if not extra.is_empty():add_case(p+Vector3(.62,0,.36),kind,extra,claimed)
	return pick

func add_drop(p,contents,claimed=false):
	if not contents.is_empty():
		var c=add_case(p,"bag",contents,claimed)
		if duel.playing:duel.dropped(c,c.items[0].id)

# Local movement and height queries share a static broad phase. Entries are
# appended in collision order so sliding around corners gives identical results.
func sector(x,z):
	return Vector2i(floori(x/AREA),floori(z/AREA))

func index_blocks():
	sectors.clear()
	walk_rects.clear()
	map_blocks.clear()
	all_blocks=range(boundary.size())
	for i in all_blocks:
		var r=boundary[i].grow(.41)
		walk_rects.append(r)
		var clip=boundary[i].intersection(Rect2(-59,-47,118,94))
		if clip.has_area():map_blocks.append(clip)
		var pad=r.grow(STRIDE_LIMIT+.01)
		var a=sector(pad.position.x,pad.position.y)
		var b=sector(pad.end.x,pad.end.y)
		for z in range(a.y,b.y+1):
			for x in range(a.x,b.x+1):
				var cell_id=Vector2i(x,z)
				if not sectors.has(cell_id):sectors[cell_id]=[]
				sectors[cell_id].append(i)

func make_paths():
	index_blocks()
	grid.region=Rect2i(-60,-48,121,97)
	grid.cell_size=Vector2.ONE
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for o in boundary:
		var r:Rect2=o.grow(0.68)
		var a=Vector2i(r.position.ceil())
		var b=Vector2i(r.end.floor())+Vector2i.ONE
		grid.fill_solid_region(Rect2i(a,b-a).intersection(grid.region),true)

func cell(p):
	var q=Vector2i(roundi(p.x),roundi(p.z))
	for radius in 6:
		var best=Vector2i(1000,1000)
		for x in range(q.x-radius,q.x+radius+1):
			for y in range(q.y-radius,q.y+radius+1):
				var v=Vector2i(x,y)
				if grid.is_in_boundsv(v) and not grid.is_point_solid(v) and q.distance_squared_to(v)<q.distance_squared_to(best):best=v
		if best.x!=1000:return best
	return Vector2i.ZERO

func nav(u,to):
	if map_id:
		u.path=city.loft.inside_path(u.p,to)
		u.last=to
		u.step=0
		u.planned=rng.randf_range(1.55,3.4)
		return
	var pts=grid.get_id_path(cell(u.p),cell(to),true)
	var path=PackedVector3Array()
	for q in pts:path.append(Vector3(q.x,0,q.y))
	u.path=path
	u.step=0
	u.planned=rng.randf_range(1.55,3.4)
	u.last=to


func move(u,v,dt):
	var dest=u.p+v*dt
	if u.n==0 and storm.floor_id>=0:
		var mid=ROOMS[storm.floor_id][4]
		dest.x=clampf(dest.x,mid.x-3.8,mid.x+3.8)
		dest.z=clampf(dest.z,mid.z-1.67,mid.z+3.6)
		u.speed=lerpf(u.speed,dest.distance_to(u.p)/maxf(dt,.001),minf(1.,dt*14.))
		u.p=dest
		return
	var here=u.p
	if map_id or here.y>0 or (u.n==0 and dest.x>=30.53 and here.x<31.3 and absf(absf(here.z)-24.)<=1.55 and absf(absf(dest.z)-24.)<=1.55):
		dest=city.loft.walk(here,dest,u.height)
		u.speed=lerpf(u.speed,dest.distance_to(here)/maxf(dt,.001),minf(1.,dt*14.))
		u.p=dest
		return
	var a=Vector2(dest.x,here.z)
	var b=Vector2(here.x,dest.z)
	var blocks=sectors.get(sector(here.x,here.z),[]) if absf(dest.x-here.x)<=STRIDE_LIMIT and absf(dest.z-here.z)<=STRIDE_LIMIT else all_blocks
	for i in blocks:
		if u.height+.006>=city.heights[i]:continue
		var g:Rect2=walk_rects[i]
		if g.has_point(a):a.x=here.x
		if g.has_point(Vector2(a.x,b.y)):b.y=here.z
	dest=Vector3(clampf(a.x,-59,59),0,clampf(b.y,-47,47))
	for other in units:
		if other.n==u.n or not other.alive:continue
		if absf(u.height+u.p.y-other.height-other.p.y)>1.6:continue
		if dest.distance_squared_to(other.p)<0.83 and dest.distance_squared_to(other.p)<here.distance_squared_to(other.p):
			dest=dest.lerp(here,0.9)
	u.speed=lerpf(u.speed,dest.distance_to(here)/maxf(dt,0.001),minf(dt*14.0,1))
	u.p=dest

func ray(a,b):
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func visible_line(a,b):
	if absf(a.y-b.y)>5. and minf(a.y,b.y)<0:return false
	if a.distance_squared_to(b)<0.05:return true
	var flat=Vector2(b.x-a.x,b.z-a.z)
	for f in fogs:
		if absf(f.p.y-a.y)>5.:continue
		var q=Vector2(f.p.x-a.x,f.p.z-a.z)
		if q.distance_to(flat*clampf(q.dot(flat)/maxf(0.01,flat.length_squared()),0,1))<2.4:return false
	return ray(a+Vector3.UP*1.15,b+Vector3.UP*1.15).is_empty()

func bus_ready():
	return time_left<=240.000001 and time_left>=119.999999

func feet(u):
	return u.p+Vector3.UP*u.height

func ground_at(p,max_y):
	if map_id and storm.floor_id<0:return city.loft.rise_floor(p,max_y)
	if p.y< -5.:return 0.
	if p.y>0.:return city.loft.rise_floor(p,max_y)
	var up=0.
	var q=Vector2(p.x,p.z)
	for i in sectors.get(sector(p.x,p.z),[]):
		if city.heights[i]<=max_y+.006 and city.heights[i]>up and walk_rects[i].has_point(q):
			up=city.heights[i]
	return up

func altitude(dt):
	if grounded:coyote=.085
	else:coyote=maxf(0,coyote-dt)
	if jump_queued>0 and coyote>0 and overlay=="":
		rise=8.05
		grounded=false
		coyote=0
		jump_queued=0
		sfx.play("jump",.62)
	jump_queued=maxf(0,jump_queued-dt)
	var floor_y=ground_at(player.p,player.height)
	rise-=21.0*dt
	var proposed=player.height+rise*dt
	if rise>0:
		var q=player.p+Vector3.UP*(player.height+1.96)
		var ceiling=ray(q,q+Vector3.UP*(rise*dt+.035))
		if not ceiling.is_empty():
			proposed=player.height
			rise=0
	if proposed<=floor_y+.001 and rise<=0:
		if not grounded and rise<-1.25:
			player.stride=0.
			Acoustics.contact(self,player,clampf(absf(rise)*.085,.28,.84))
			cushion=minf(1.,absf(rise)*.13)
		player.height=floor_y
		rise=0.
		grounded=true
	else:
		grounded=false
		player.height=proposed
	cushion=maxf(0.,cushion-dt*5.4)
	player.body.air=not grounded
	player.body.squash=cushion
	player.body.gap=player.height-floor_y

func switch_view():
	first_person=not first_person
	pitch=clampf(pitch,-1.02,.75)
	follow(1.)
	save_profile(true)


func follow(dt):
	weapon.settle(self,dt)
	var basis=Basis.from_euler(Vector3(pitch+punch,yaw+weapon.side,0))
	look=-basis.z
	var target=feet(player)+Vector3.UP*((1.67 if first_person else 1.62)-.52*low-1.12*flat)
	var offset=basis.x*(.57*lean if first_person else 0.)
	if first_person and absf(lean)>.01:
		var edge=ray(target,target+offset)
		if not edge.is_empty():offset=offset.limit_length(maxf(0.,target.distance_to(edge.position)-.14))
	target+=offset
	focus_blend=lerpf(focus_blend,1. if aimed and not weapon.blocked else 0.,1.-exp(-dt*weapon.ADS[player.gun]))
	var stride=weapon.gait if settings[4] else 0.
	var bob=.018*sin(dist_step*3.8)*stride+(.01*sin(clock*2.8) if first_person and settings[4] else 0.)
	target.y+=bob-(.09*cushion if settings[4] else 0.)
	cam.rotation=Vector3(pitch+punch,yaw+weapon.side,-lean*.135 if first_person else 0.)
	shoulder_mix=lerpf(shoulder_mix,float(shoulder),1.-exp(-dt*13.))
	if first_person:
		cam.position=target
		cam.near=.029
		player.body.visible=false
	else:
		var want=target+Vector3.UP*.03+basis.x*.77*shoulder_mix+basis.z*lerpf(4.07,2.48,focus_blend)
		var block=ray(target,want)
		var length=target.distance_to(want)
		if not block.is_empty():length=maxf(.14,target.distance_to(block.position)-.23)
		spring=minf(length,lerpf(spring,length,minf(1,dt*10)))
		var lens=target+target.direction_to(want)*spring
		lens.y=maxf(player.p.y+.21,lens.y)
		cam.position=lens
		cam.near=.075
		player.body.visible=spring>1.05
	cam.fov=lerpf(71.0 if first_person else 65.0,ZOOM[player.gun],focus_blend)
	weapon.posture(self,dt)
	hand_lift=lerpf(hand_lift,1. if casting<0 and search==null and player.laugh<=1.37 else 0.,1.-exp(-dt*20.))
	handheld.visible=not player.body.visible and hand_lift>.025 and not (player.gun in [8,16] and focus_blend>.72)
	if handheld.visible:
		var flash=clampf(player.arm/.135,0,1)
		var sway=sin(dist_step*1.95)*stride
		handheld.scale=Vector3.ONE*.151
		handheld.position=Vector3(.062+.0045*sway,-.046-.006*bob,-.127).lerp(Vector3(.030,-.044,-.146),focus_blend)
		handheld.position.z+=flash*flash*.008
		handheld.position.y+=bob*.12-.115*(1.-hand_lift)-.012*slide_pose
		handheld.rotation=Vector3(.073+flash*.072,.155-.08*focus_blend,-.074+.021*sway)
		if player.gun in [8,16]:
			handheld.position+=Vector3(.008,-.024,-.045)
			handheld.position.y-=.052*focus_blend
		weapon.pose(self)

func interact():
	if search!=null:return
	nearest_pickup()
	if map_id and city.nearby>=0 and grounded and slide<=0.:
		city.operate(self)
		return
	if market.near>=0:
		market.start(self)
		return
	if storm.near>=0 and grounded and slide<=0.:
		if storm.near==4 and storm.floor_id<0 and not storm.opened[4] and not market.passed and market.known():
			market.typed=""
			panel("keypad")
			return
		storm.lift()
		return
	if relay.nearby:
		relay.begin()
		return
	if near_item==null:
		tell("靠近道具箱或掉落背包，按 "+bind_name("use")+" 搜索",1.3)
		return
	if not grounded or slide>0:
		tell("站稳后再搜索",1)
		return
	if near_item.kind=="vault" and time_left>360:
		tell("展柜将在倒计时 06:00 解锁")
		return
	if duel.request(near_item):open_loot(near_item)

func open_loot(c):
	search=c
	search.opened=true
	search_t=0.0
	last_loot=-1
	collect_all=false
	notice=""
	panel("loot")
	spares_view=search.items.is_empty() and Outfit.available(search,kit)
	sfx.play("open")
	for u in units:
		if is_same(u.target,search):
			u.target=null
			u.search=0.0
			u.ai=0.0

func scan_tick(dt):
	if search==null:return
	if player.p.distance_to(search.p)>3:
		panel("")
		return
	search_t+=dt
	for o in search.items:
		if o.pop>0:o.pop=maxf(0.,o.pop-dt)
	var current=scan_target()
	if current!=null:
		current.scan+=dt
		if current.scan>=scan_duration(current.id):
			current.scan=-1.
			current.pop=.40
			last_loot=current.id
			if ITEMS[current.id][4]==5:
				laugh(player,true,current.id==HEART)
				if not current.seen:log_raid("发现"+ITEMS[current.id][0],4)
			sfx.play("rare" if ITEMS[current.id][4]>=4 else "reveal",.76)
	search.known=todo()==0
	if search.known:
		if not search.credited:
			record_scans+=1
			if search.has("room") and search.room not in explored:
				var name_=ROOMS[search.floor_id][0] if search.floor_id>=0 else city.districts[search.room].spec[1]
				log_raid("搜索"+name_,1)
			elif search.kind=="vault":log_raid("搜完黄金展柜",2)
			if search.has("upper"):
				if search.p.y<8.:advance(25)
				elif search.kind=="pc":city.loft.mission(self,true)
		storm.gift(search)
		var clue_new=not search.credited and search.has("clue")
		count_scan(search)
		if clue_new:
			sfx.play("rare")
			log_raid("获得黑市密码片段",2)
			tell("黑市密码  ·  "+market.code_text()+("   前往 5 号梯" if market.known() else "   打开地图找下一处"),3.8)
			if pin==search.p:
				pin=storm.doors[4]
				for other in market.clues:
					if not other.credited:
						pin=other.p
						break
		if search.has("relay"):relay.complete()
	if collect_all and search.known:take_contents()

func update_lids(dt):
	for c in pickups:
		if c.kind in ["bag","vault"] or not c.opened or c.lift>=1.:continue
		c.lift=move_toward(c.lift,1.,dt*3.5)
		var lid=c.model.get_node("Lid")
		if c.has("relay"):lid.position.z=.46*smoothstep(0.,1.,c.lift)
		elif c.kind in ["cash","film"]:lid.position.z=.39*smoothstep(0.,1.,c.lift)
		elif c.kind in ["case","brief","makeup"]:lid.rotation.x=-1.52*smoothstep(0.,1.,c.lift)
		else:lid.rotation.y=-1.36*smoothstep(0.,1.,c.lift)

func bot_pickup(u,c):
	if c==null or c.used or c.has("relay") or c.has("clue") or c.items.is_empty() or is_same(c,search):return
	c.opened=true
	var before=u.items.size()
	var bounds=Vector2i(5,2) if u.n in [3,4] and c.kind!="vault" and not gold_taken else Vector2i(5,4)
	for o in c.items.duplicate():
		var scan=o.scan
		o.scan=-1.
		if Grid.quick(c.items,u.items,bounds,o.uid):
			if ITEMS[o.id][4]==5:
				laugh(u,true,o.id==HEART)
		else:o.scan=scan
	if before==u.items.size():u.packed=true
	if c.items.is_empty():c.known=true
	if c.items.is_empty() and not Outfit.available(c,kit):
		c.used=true
		c.model.visible=c.kind not in ["vault","bag"]
		if c.kind=="vault":
			gold_taken=true
			tell("核心展柜已被搜空" if map_id else "一号棚展柜已被搜空",3.)

func nearest_pickup():
	near_item=null
	if map_id:city.refresh(self)
	storm.nearby()
	market.refresh_near(self)
	var best=2.85
	for c in pickups:
		if c.used or not storm.same_floor(c) or absf(c.p.y-player.p.y)>2.2:continue
		var d=player.p.distance_to(c.p)
		if d>=best:continue
		if c.kind in INDOOR and player.p.distance_squared_to(c.model.position)>9.7344:continue
		if visible_line(feet(player),c.p):
			near_item=c
			best=d
	if near_item!=null and near_item.kind=="bag" and best<1.15:storm.near=-1
	relay.refresh()

func laugh(u,automatic=false,diamond=false):
	if automatic and u.n==0 and storm.quiet>0.:return
	if not automatic and u.cool>0:return
	if duel.playing and u.n==0:duel.send(["laugh"])
	u.laugh=3.0
	u.cool=12.0
	if diamond:u.fever=2.
	var radius=38. if diamond or u.role=="台长" else 25.
	audio_at("laugh_director" if u.role=="台长" else "laugh",u.p,radius)
	for v in units:
		if u.n==v.n or not v.alive or absf(v.p.y-u.p.y)>5 or v.p.distance_to(u.p)>radius or (u.elite and v.elite):continue
		if v.guard and u.p.y<=0.:continue
		if v.n==0:
			sound_mark.append({"p":u.p,"time":2.0})
		elif not v.flee and v.role not in ["鼠鼠","胆小"] and (v.role=="猛攻" or rng.randf()<0.69):
			v.threat=u.p
			v.ttl=4.2
			v.planned=0.0

func audio_at(k,point,radius=18.0):
	if absf(point.y-player.p.y)>5.:return
	var d=point.distance_to(player.p)
	if d>radius:return
	var pan=cam.global_basis.x.dot(player.p.direction_to(point))
	sfx.play(k,clampf(1-d/radius,0.12,1),pan)

func use_heal():
	if heals<=0:tell("清洁汽水已用完")
	elif player.damage<=0:tell("护盾完好")
	elif player.recover>0:tell("汽水冷却中")
	else:
		treated+=mini(player.damage,4)
		player.damage=maxi(0,player.damage-4)
		player.recover=5.0
		heals-=1
		sfx.play("heal")
		tell("清洁汽水  ·  已恢复护盾")

func mist():
	if mists==0:
		tell("没有泡沫幕布")
		return
	mists-=1
	var at=player.p+Vector3(look.x,0,look.z).normalized()*2
	if duel.playing:duel.send(["fog",at.x,at.y,at.z])
	cloud(at)

func cloud(at):
	var obj=Node3D.new()
	field.add_child(obj)
	obj.position=at
	var m=StandardMaterial3D.new()
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color=Color(0.87,1,1,0.8)
	var base=SphereMesh.new()
	base.radius=1.17
	base.height=2.34
	base.radial_segments=14
	base.rings=8
	var fog=MultiMesh.new()
	fog.transform_format=MultiMesh.TRANSFORM_3D
	fog.mesh=base
	fog.instance_count=22
	# Equal smoke coverage on both peers, independent of combat random events.
	for j in 22:
		var angle=j*2.4
		var radius=sqrt(j/21.)*1.77
		fog.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3(cos(angle)*radius,.37+float((j*7)%11)*.17,sin(angle)*radius)))
	var layer=MultiMeshInstance3D.new()
	layer.multimesh=fog
	layer.material_override=m
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.add_child(layer)
	fogs.append({"p":at,"obj":obj,"mat":m,"time":6.0})
	audio_at("smoke",at)

func glow_trace(idx):
	var obj=MeshInstance3D.new()
	if not tracer_lib.has(idx):
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(GUNS[idx][4]).lightened(.16)
		var sphere=SphereMesh.new()
		sphere.radius=.081
		sphere.height=.72
		sphere.radial_segments=10
		sphere.rings=4
		sphere.material=mat
		tracer_lib[idx]=sphere
	obj.mesh=tracer_lib[idx]
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj

func reload_gun():
	if player.gun==BLADE or tactics.swap>0.:return
	if reloading>0. or wheel_held or casting>=0 or player.laugh>1.37 or relay.tuning or overlay!="":return
	if mag>=mini(ammo,MAGS[player.gun]):return
	volley=0
	aimed=false
	reloading=LOAD_TIME[player.gun]
	sfx.play("reload",.95)

func load_step(dt):
	if reloading<=0.:return
	if casting>=0 or relay.tuning or player.laugh>1.37:
		reloading=0.
		return
	if reloading>.31 and reloading-dt<=.31:sfx.play("lock")
	reloading=maxf(0.,reloading-dt)
	if reloading==0.:mag=mini(ammo,MAGS[player.gun])

func impact(point,normal):
	if normal.length_squared()<.5:return
	var obj=MeshInstance3D.new()
	if not tracer_lib.has("mark"):
		var m=CylinderMesh.new()
		m.top_radius=.06
		m.bottom_radius=.074
		m.height=.009
		m.radial_segments=8
		var ink=StandardMaterial3D.new()
		ink.albedo_color=Color("22313c")
		m.material=ink
		tracer_lib["mark"]=m
	obj.mesh=tracer_lib["mark"]
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(obj)
	obj.position=point+normal*.009
	obj.quaternion=Quaternion(Vector3.UP,normal)
	marks.append(obj)
	if marks.size()>64:marks.pop_front().queue_free()

func fire(u,to,echo=false):
	if (u.cd>0 and not echo) or u.laugh>1.92:return
	if u.n==0:
		if tactics.swap>0. or reloading>0. or (u.gun!=BLADE and (ammo<=0 or mag<=0)):return
	elif u.fuel<=0:return
	var at=feet(u)+Vector3.UP*1.35*u.size
	if u.n==0:at=weapon.origin(self)
	var dir=at.direction_to(to)
	if u.n==0 and weapon.obstructed(self,at,dir):
		volley=0
		weapon.blocked=true
		return
	if u.n!=0:
		var r=(.46+u.p.distance_to(to)*.049)*[1.1,1.,.92,.85][difficulty]
		dir=at.direction_to(to+Vector3(rng.randf_range(-r,r),rng.randf_range(-r,r),rng.randf_range(-r,r)))
	elif dir.dot(look)<0:return
	if not echo:u.cd=GUNS[u.gun][3] if u.n==0 else rng.randf_range(1.19,2.24)*[1.,.87,.74,.59][difficulty]*(.62 if u.raging else 1.)
	u.arm=.135
	if u.n==0:
		if u.gun!=BLADE:
			ammo-=1
			mag-=1
			weapon.recoil(self)
		if u.gun==BLADE:melee_ids[raid_shots+melee_ids.size()+1]=true
		else:raid_shots+=1
		if u.gun in [7,19]:
			volley=mini(mag,volley-1 if echo else 2)
			volley_cd=.103
		if mag==0:reload_gun()
	else:u.fuel-=1
	var action_id=raid_shots+melee_ids.size() if u.n==0 else 0
	if duel.playing:duel.send(["shot",at.x,at.y,at.z,dir.x,dir.y,dir.z,action_id,u.gun,grade if u.gun<PRIMARY else 1])
	launch_round(u,at,dir,action_id)

func launch_round(u,at,dir,round_id=0,catchup=0.,level=0):
	if level==0:level=grade if u.n==0 and u.gun<PRIMARY else 1
	if u.gun!=BLADE:weapon.discharge(self,u,at,dir)
	if not duel.playing and u.gun!=BLADE:tactics.heard(self,u.p,14.+difficulty*3. if u.n==0 else 10.,u.n)
	var trigger={"connected":false,"round_id":round_id}
	for arc in ([-.095,0.,.095] if u.gun in [6,14,18] else [0.]):
		var travel=dir.rotated(Vector3.UP,arc)
		var obj=glow_trace(u.gun)
		obj.visible=u.n!=0 and u.gun!=BLADE
		field.add_child(obj)
		obj.position=at
		obj.quaternion=Quaternion(Vector3.UP,travel)
		shots.append({"owner":u.n,"weapon_id":u.gun,"level":level,"trigger":trigger,"catchup":catchup,"v":travel*((138 if u.gun in [8,16] else (74 if u.gun in [5,15] else 49)) if u.n==0 or duel.playing else 17+difficulty*1.5),"t":.042 if u.gun==BLADE else 1.65,"obj":obj})
	audio_at("throw" if u.gun==BLADE else "pulse"+str(u.gun),u.p,20)

func target_at_center():
	var orig=cam.position
	var end=orig+look*(137. if player.gun in [8,16] else 74.)
	var wall=ray(orig,end)
	if not wall.is_empty():end=wall.position
	var best=orig.distance_to(end)+0.12
	for u in units:
		if u.n==0 or not u.alive:continue
		var mid=feet(u)+Vector3.UP*u.size
		var t=(mid-orig).dot(look)
		if t<0 or t>best:continue
		var q=orig+look*t
		if Vector3(q.x,clampf(q.y,mid.y-0.48,mid.y+0.53),q.z).distance_to(q)<0.65 and Vector2(q.x-mid.x,q.z-mid.z).length()<0.66:
			end=Vector3(mid.x,clampf(q.y,mid.y-.65*u.size,mid.y+.86*u.size),mid.z)
			best=t
	return end

func setup_sparks():
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var sphere=SphereMesh.new()
	sphere.radius=.067
	sphere.height=.134
	sphere.radial_segments=8
	sphere.rings=4
	sphere.material=m
	spark_batch=MultiMesh.new()
	spark_batch.transform_format=MultiMesh.TRANSFORM_3D
	spark_batch.use_colors=true
	spark_batch.mesh=sphere
	spark_batch.instance_count=MAX_SPARKS
	spark_batch.visible_instance_count=0
	var layer=MultiMeshInstance3D.new()
	layer.multimesh=spark_batch
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(layer)

func burst(at,col):
	if spark_batch==null:setup_sparks()
	var tint=Color(col)
	for i in mini(9,MAX_SPARKS-flecks.size()):
		var v=Vector3(visual_rng.randf_range(-2.,2.),visual_rng.randf_range(.12,3.),visual_rng.randf_range(-2.,2.))
		flecks.append([at,v,.4,tint])

func tick_sparks(dt):
	if flecks.is_empty():return
	for i in range(flecks.size()-1,-1,-1):
		var p=flecks[i]
		p[2]-=dt
		if p[2]<=0.:
			flecks[i]=flecks[-1]
			flecks.pop_back()
			continue
		p[1].y-=7.*dt
		p[0]+=p[1]*dt
	for i in flecks.size():
		var p=flecks[i]
		spark_batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(p[2]*2.5)),p[0]))
		spark_batch.set_instance_color(i,p[3])
	spark_batch.visible_instance_count=flecks.size()

func signal_hit(area,absorbed,broken):
	# Keep decisive feedback visible when several pellets arrive in the same frame.
	var kind="break" if broken else ("precision" if area==0 else ("plate" if absorbed else "hit"))
	if feedback>.10 and (impact_kind=="break" or (impact_kind=="precision" and kind in ["plate","hit"])):return
	impact_kind=kind
	feedback=.19
	hit_guard=.26 if absorbed or broken else 0.
	confirmation=("击破头盔" if area==0 else "击破护甲") if broken else ("头部命中" if area==0 else "")
	confirm_left=.49
	sfx.play(kind,.82 if broken else 1.)

func hit(v,owner,area=-1,round_id=0,id=-1,level=1,blast=0,effect=-1):
	if not v.alive:return
	var gun=units[owner].gun if id<0 else id
	var delta=GUNS[gun][2] if owner==0 else (3 if difficulty>=2 and gun>=3 else 2)
	if owner!=0 and v.n!=0:delta=1
	if (v.elite and units[owner].elite) or (v.guard and units[owner].guard):return
	if owner==0 and v.n!=0 and area==0:delta*=2
	var absorbed_net=0
	var broken=false
	if duel.playing and v.n==0:delta=GUNS[gun][2]*(2 if area==0 else 1)
	if blast>0:delta=blast
	if area in [0,1]:
		var piece=v.armor[area]
		var before_hp=piece[1]
		var absorbed=Outfit.absorb(piece,delta,level)
		broken=before_hp>0 and piece[1]==0
		absorbed_net=absorbed
		delta-=absorbed
		if absorbed>0 or broken:
			if v.n==0:
				blocked+=absorbed
				gear_hit=area
				gear_flash=1.6
				gear_note=Outfit.LABEL[area]+("已损坏" if piece[1]==0 else "抵消 %d 格"%absorbed)
				if broken:sfx.play("break",.62)
			if piece[1]==0 and not v.elite:v.body.wear(v.armor)
	var applied=mini(v.max_hp-v.damage,delta)
	if owner==0 and v.n!=0:raid_harm+=applied
	v.damage=mini(v.max_hp,v.damage+delta)
	if v.n==0:
		harm_taken+=applied
		var place="头部" if area==0 else ("躯干" if area==1 else "腿部")
		var source=tactics.NAMES[effect] if effect>=0 else GUNS[gun][0]
		if owner==0:source="自身"+source
		last_wound=source+" · "+place+"  −%d 格"%applied
		var detail=("  抵消 %d"%absorbed_net if absorbed_net else "")+("  破甲" if broken else "")
		if v.damage<v.max_hp:log_raid(last_wound+detail,4)
		else:last_wound+=detail
		unhurt=false
		relay.cancel()
		market.stop()
		var from=units[owner].p-v.p
		from.y=0.
		if from.length_squared()>.01:
			for j in range(bearings.size()-1,-1,-1):
				if bearings[j].dir.dot(from.normalized())>.94:bearings.remove_at(j)
			bearings.append({"dir":from.normalized(),"left":.92,"shield":delta==0})
			if bearings.size()>4:bearings.pop_front()
		if casting>=0:cancel_aid("受击中断")
		hurt=0.50
		sfx.play("hurt")
		if v.damage>=7:tell("护盾告急，长按 "+bind_name("wheel")+" 选择补给")
	else:
		v.healing=0.
		v.stand=0.
		v.threat=units[owner].p
		v.ttl=4.3
		v.planned=0.0
	if owner==0 and v.n!=0:
		signal_hit(area,absorbed_net,broken)
	if duel.playing and v.n==0:
		duel.last_hit=area if owner!=0 else -2
		if owner!=0 and (round_id>0 or blast>0):
			duel.send(["ack",applied,area,absorbed_net,int(broken),round_id])
	if v.damage>=v.max_hp:defeat(v,owner,area)

func defeat(v,owner,area):
	if not v.alive:return
	v.alive=false
	if v.n==0:
		finish(false,"致命伤  ·  "+last_wound if last_wound!="" else "护盾耗尽")
		return
	audio_at("out",v.p,25)
	var goods=[]
	for b in v.items:goods.append(b)
	v.items=[]
	if v.role=="台长":goods=[choose_tier([115,116,117] if map_id else [61,62,63]),43,45]
	elif v.role=="保镖":goods=[56,54]
	elif goods.is_empty() and not duel.playing:goods.append(rng.randi_range(1,6))
	var remains=add_case(v.p,"bag",goods)
	remains.spares={"gun":v.gun if v.gun<PRIMARY else v.original,"pair":v.armor.duplicate(true),"pack":v.pack,"aid":[mini(1,v.med),int(v.elite or v.role=="富豪" or v.n%3==0)]}
	remains.spares.rig=v.get("rig",clampi(v.pack+1,1,6))
	if v.has("saved_aid"):remains.spares.aid=v.saved_aid
	if v.role=="台长":
		remains.director=true
		remains.model.scale=Vector3.ONE*1.58
		storm.parcel_marker=remains
		audio_at("laugh_director",v.p,35.)
	if owner==0:
		confirmation="爆头击退" if area==0 else "击退"
		confirm_left=.68
		kills+=1
		var meters=roundi(feet(player).distance_to(feet(v)))
		weapon.longest=maxi(weapon.longest,meters)
		if area==0:weapon.heads+=1
		log_raid(("爆头击退" if area==0 else "击退")+v.label+"  ·  %d 米"%meters,3)
		advance(0)
		if area==0:advance(29)
		if v.guard:city.loft.mission(self,false)
		advance(1,kills,true)
		if difficulty>=1:advance(2)
		if difficulty==3:advance(5)
		for room in city.rooms:
			if Rect2(Vector2(room[0].x,room[0].z)-room[1]*.5,room[1]).has_point(Vector2(v.p.x,v.p.z)):
				advance(3)
				break
		var pay=KILL_PAY[difficulty]+storm.bonus(v)
		coins+=pay
		bounty+=pay
		save_profile(true)
		var caption="密令生效  ·  2 号梯免钥匙" if v.guard and city.loft.unlocked() else (("悬赏完成  ·  " if storm.bonus(v) else "击退 ")+v.label)
		tell(caption+"   ·   +"+money(pay)+" 蛙币")
	v.down=2.9

func tick_shots(dt):
	for i in range(shots.size()-1,-1,-1):
		var s=shots[i]
		var a=s.obj.position
		var flight=dt+s.get("catchup",0.)
		s.catchup=0.
		var id=s.get("weapon_id",units[s.owner].gun)
		var level=s.get("level",1)
		if id==BLADE:flight=minf(s.t,flight)
		var b=a+s.v*flight
		s.t-=flight
		if id!=BLADE and not s.obj.visible and s.t<1.64:s.obj.visible=true
		var wall=ray(a,b)
		if not wall.is_empty():b=wall.position
		var victim=null
		var area=-1
		var best=INF
		for u in units:
			if not u.alive or u.n==s.owner or (u.elite and units[s.owner].elite) or (u.guard and units[s.owner].guard):continue
			var base=feet(u)
			var top=1.48*u.size
			var radius=.60*u.size
			if u.n==0:
				top-=.48*low+1.05*flat
				radius-=.22*flat
				base+=Vector3.RIGHT.rotated(Vector3.UP,yaw)*lean*clampf((a.y-base.y-.34)*.39,.03,.56)
			elif duel.playing:
				top-=.48*u.body.crouch+1.05*u.body.prone
				radius-=.22*u.body.prone
				base+=u.dir.cross(Vector3.UP)*u.body.lean*clampf((a.y-base.y-.34)*.39,.03,.56)
			var q=Geometry3D.get_closest_point_to_segment(base+Vector3.UP*(top*.67),a,b)
			var center=base+Vector3.UP*clampf(q.y-base.y,minf(.45,top),top)
			if q.distance_squared_to(center)<radius*radius and a.distance_squared_to(q)<best:
				best=a.distance_squared_to(q)
				victim=u
				var height=(q.y-base.y)/u.size
				if u.n==0:height+=low*.46+flat*.93
				area=0 if height>=1.53 else (1 if height>=.62 else -1)
				if u.n==0 and flat>.65:area=1
				elif u.n==1 and duel.playing:
					height+=u.body.crouch*.46+u.body.prone*.93
					area=1 if u.body.prone>.65 else (0 if height>=1.53 else (1 if height>=.62 else -1))
		if victim==null and s.owner!=0 and id!=BLADE:Acoustics.flyby(self,s,a,b)
		s.obj.position=b
		if victim!=null or s.t<=0. or not wall.is_empty() or b.y< -11.:
			if victim==null and not wall.is_empty() and wall.collider.has_meta("pane"):
				wall.collider.collision_layer=0
				wall.collider.visible=false
				if duel.playing and duel.host:duel.send(["window",city.loft.windows.find(wall.collider)])
				audio_at("glass",b,27.)
				if s.owner==0:advance(24)
				for j in 3:burst(b+Vector3.UP*.16*j,"a7efff")
			else:
				if victim==null and not wall.is_empty() and s.owner==0 and id!=BLADE:impact(b,wall.normal)
				if id!=BLADE or victim!=null:burst(b,GUNS[id][4] if victim==null else "ffdf8c")
			s.obj.queue_free()
			shots.remove_at(i)
			if victim!=null:
				if not duel.playing and s.owner==0 and s.has("trigger") and not s.trigger.connected:
					s.trigger.connected=true
					if id==BLADE:melee_hits+=1
					else:raid_hits+=1
				if not duel.playing:hit(victim,s.owner,area,0,id,level)
				elif duel.host:
					if victim.n==0:hit(victim,1,area,s.trigger.round_id,id,level)
					else:duel.send(["hurt",area,s.trigger.round_id,id,level])
			if screen!="field":return
	tick_sparks(dt)
	for i in range(fogs.size()-1,-1,-1):
		var f=fogs[i]
		f.time-=dt
		f.obj.rotation.y+=dt*0.25
		f.mat.albedo_color.a=0.84*clampf(f.time,0,1)
		f.obj.scale=Vector3.ONE*clampf((6.0-f.time)*3,0.07,1.0)
		if f.time<=0:
			f.obj.queue_free()
			fogs.remove_at(i)

func shelter(u,from):
	var plan=Cover.choose(self,u,from,true)
	if not plan.is_empty():return plan.path[-1]
	if map_id:return city.loft.graph.get_point_position(city.loft.closest(u.p+from.direction_to(u.p)*6.5))
	var best=u.p
	var rating=-INF
	for i in 9:
		var pt=cell(u.p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9.)*6.8)
		var place=Vector3(pt.x,0,pt.y)
		var score=place.distance_to(from)+(0. if visible_line(from,place) else 13.)
		if score>rating and not grid.get_id_path(cell(u.p),pt,true).is_empty():
			best=place
			rating=score
	return best

func ai_decide(u):
	var closest=null
	var min_d=13.7+1.5*difficulty
	for v in units:
		if v.n==u.n or not v.alive or (v.elite and u.elite) or absf(v.p.y-u.p.y)>5:continue
		var d=u.p.distance_to(v.p)
		if v.guard:continue
		if v.n!=0 and d>8.8:continue
		if d<min_d and visible_line(feet(u),feet(v)):
			closest=v.n
			min_d=d
	u.aim=closest
	if u.grenade and not u.shifting and closest==0 and initial>9. and min_d>6. and min_d<14. and initial-tactics.last_ai>8. and u.laugh<=1.37:
		var at=feet(u)+Vector3.UP*1.4
		var v=(feet(player)-at)/1.18+Vector3.UP*10.15
		tactics.launch(self,u.n,[1,1,0,3][difficulty],at,v)
		u.grenade=false
		tactics.last_ai=initial
		u.cd=1.2
	if u.elite:
		u.patrol=true
		if u.role=="台长" and closest!=null and u.cool<=0.:
			laugh(u)
			for guard in storm.team:
				if guard.alive and guard.n!=u.n:
					guard.threat=units[closest].p
					guard.ttl=5.
					guard.planned=0.
		return
	if u.role=="暴走":
		if u.cool<=0.:laugh(u)
		u.patrol=true
		return
	if u.smoke and u.damage>=4 and closest!=null and min_d<11.:
		u.smoke=false
		cloud(u.p+u.p.direction_to(units[closest].p)*1.8)
	if (u.role in ["鼠鼠","胆小"] or (u.damage>=5 and u.med>0 and u.recover<=0.)) and closest!=null and u.rest<=0 and not u.flee:
		Cover.cancel(u)
		u.cover=shelter(u,units[closest].p)
		u.rest=3.3
		u.stand=0.
		u.planned=0.
	if u.damage>=5 and u.recover<=0 and u.med>0 and closest==null and not u.flee:
		Cover.cancel(u)
		u.healing=1.65
		u.stand=1.65
		return
	if u.role=="埋伏" and not u.flee and time_left>105.:
		u.patrol=true
		u.target=null
		return
	if u.role=="猛攻" and closest!=null:
		u.threat=units[closest].p
		u.ttl=3.
		u.stand=0.
	if storm.event==0 and storm.parcel!=null and is_same(u.target,storm.parcel) and not u.target.used and not u.packed and not is_same(search,u.target):return
	var keeper=u.n in [3,4]
	var saving=not map_id and keeper and not gold_taken and time_left>75.
	var ready=u.packed or slots(u.items)>=12 or worth(u.items)>=[0,111000,119000,420000,370000,48000,120000,310000,213000,120000,175000,300000][u.n%12]
	if saving:
		u.flee=false
		if time_left<=360.:
			if not is_same(vault,search):
				if not is_same(u.target,vault):u.search=0.
				u.target=vault
				u.patrol=false
				return
			u.target=null
			u.patrol=true
			return
		if u.packed or u.items.size()>=3 or slots(u.items)>=6:
			u.patrol=true
			u.target=null
			return
	else:
		if time_left<64. or (u.damage>=8 and not u.items.is_empty()):u.flee=true
		if (ready and initial>=u.leave_at) or (keeper and gold_taken):u.flee=true
		if u.flee:
			u.patrol=false
			return
		if ready:
			u.patrol=true
			u.target=null
			return
	u.patrol=false
	if not map_id and not is_same(vault,search) and not gold_taken and time_left<=360. and u.p.length()<24.:
		if not is_same(u.target,vault):u.search=0.
		u.target=vault
	if u.target==null or u.target.used or u.target.items.is_empty() or is_same(u.target,search):
		var score=INF
		u.target=null
		for c in pickups:
			if map_id and (city.in_cell(c.p) or c.kind=="vault"):continue
			if c.used or c.p.y>0 or c.has("relay") or c.has("clue") or c.items.is_empty() or c.floor_id!=-1 or is_same(c,search) or (c.kind=="vault" and time_left>360):continue
			var rank=u.p.distance_to(c.p)+rng.randf()*9.0
			if u.n in [1,2] and c.p.length()<24:rank+=19
			if c.kind=="bag":rank*=0.66
			if u.role=="富豪" and c.kind in PREMIUM_GOLD:rank*=.52
			if u.role=="鼠鼠" and c.kind in INDOOR:rank*=.76
			if rank<score:
				score=rank
				u.target=c
		u.planned=0
		u.search=0
		if u.target==null and (time_left<360 or u.n not in [3,4]):u.flee=true

const WATCH=[Vector3(44,4.5,-15),Vector3(41,4.5,-19),Vector3(44,4.5,6),
	Vector3(44,4.5,15),Vector3(41,4.5,19),Vector3(44,4.5,-6)]

func sentry_step(u,dt):
	if u.stand>0.:return
	var mate=units[u.mate]
	var seen=player.p.y>0. and u.p.distance_to(player.p)<23. and visible_line(feet(u),feet(player))
	if seen:
		u.dir=u.p.direction_to(feet(player))
		if u.ai<=0.:
			u.ai=.36
			u.threat=player.p
			u.ttl=5.
			if mate.alive:
				mate.threat=player.p
				mate.ttl=4.
		if u.rest<=0. and initial>5. and u.cd<=0.:fire(u,feet(player)+Vector3.UP*1.1)
	if u.damage>=5 and u.med>0 and u.recover<=0.:
		u.med-=1
		u.rest=3.3
		u.recover=14.
		u.planned=0.
		var side=signf(u.p.z) if absf(u.p.z)>1. else u.side
		u.cover=city.WATCHPOINTS[1] if map_id else Vector3(43.,9.,side*19.) if u.p.y>=8. else Vector3(47.,4.5,side*15.)
	if u.rest>0. and u.rest<=dt:
		u.damage=maxi(0,u.damage-3)
		audio_at("heal",u.p)
	var target=WATCH[u.post] if not map_id else city.WATCHPOINTS[u.post]
	var speed=2.65
	if u.rest>0.:
		target=u.cover
		speed=4.7
	elif u.ttl>0. and u.threat!=null:
		target=u.threat
		speed=3.65
		if map_id:target=u.threat
		elif target.y<4.5:target=Vector3(42.,4.5,signf(target.z)*24.)
		elif mate.alive and u.side>0 and absf(target.z)>12. and absf(target.z)<21.:
			target.x=clampf(target.x+(-3. if target.x>43. else 3.),30.,50.)
		if seen and u.p.distance_to(player.p)<(8. if u.side<0 else 4.):speed=0.
	elif u.p.distance_to(target)<.54:
		u.post=(u.post+1)%WATCH.size()
		u.planned=0.
		speed=0.
	if u.planned<=0. or target.distance_to(u.last)>1.4:
		u.path=city.loft.inside_path(u.p,target)
		u.step=0
		u.last=target
		u.planned=.85
	while u.step<u.path.size() and u.p.distance_to(u.path[u.step])<.13:u.step+=1
	var v=Vector3.ZERO
	if u.step<u.path.size():
		v=u.path[u.step]-u.p
		v.y=0.
		v=v.limit_length(speed*dt)/dt
	if not seen and v.length()>.1:u.dir=v.normalized()
	move(u,v,dt)

func ai_step(u,dt):
	u.shift_cd=maxf(0.,u.shift_cd-dt)
	u.rest=maxf(0.,u.rest-dt)
	u.ai-=dt
	u.ttl-=dt
	u.stand-=dt
	u.planned-=dt
	if u.blind>0.:
		u.blind-=dt
		u.speed=0.
		return
	if u.healing>0.:
		u.healing-=dt
		u.speed=0.
		if u.healing<=0.:
			u.med-=1
			u.damage=maxi(0,u.damage-4)
			u.recover=18.
			audio_at("heal",u.p)
		return
	if u.guard:
		sentry_step(u,dt)
		return
	if u.ai<=0:
		ai_decide(u)
		u.ai=rng.randf_range(0.24,0.48)
	if Cover.advance(self,u,dt):return
	var speed=3.4+.26*difficulty
	var to=u.last
	if u.flee:
		to=GATES[u.exit]
		if bus_ready() and time_left>131 and u.p.distance_to(GATES[2])<u.p.distance_to(to):to=GATES[2]
		speed=4.9+.21*difficulty
		if u.p.distance_to(to)<2.8:
			u.ex+=dt
			if u.ex>=(5.0 if to==GATES[2] else 8.0):
				u.body.visible=false
				u.alive=false
				return
			speed=0.0
		else:u.ex=0.0
	elif u.rest>0 and u.cover!=null:
		to=u.cover
		speed=5.35 if u.p.distance_to(to)>.8 else 0.
	elif u.ttl>0 and u.threat!=null:to=u.threat
	elif u.elite:
		var angle=(floori(initial/7.)+u.n%3)*PI*.5
		to=city.CELL+Vector3.RIGHT.rotated(Vector3.UP,angle)*3. if map_id else Vector3.RIGHT.rotated(Vector3.UP,angle)*8.
		if u.role=="保镖" and storm.boss.alive:
			to=storm.boss.p+Vector3.RIGHT.rotated(Vector3.UP,angle)*3.
		speed=0. if to.distance_to(u.p)<1. else 2.6
	elif u.patrol and u.role=="埋伏":
		to=(city.LOCK if map_id else Vector3(-8,0,-4)) if not gold_taken and initial<210.-difficulty*36. else GATES[u.exit].move_toward(Vector3.ZERO,7.)
		speed=0. if to.distance_to(u.p)<2. else 3.4
	elif u.patrol:
		var lane=city.ROUNDS[u.n%city.ROUNDS.size()] if map_id else PATROLS[u.n%PATROLS.size()]
		var phase=(floori(initial/13.)+u.n)%lane.size()
		to=lane[phase]
		speed=5.65 if u.role=="暴走" else 2.14+.22*difficulty
		if u.p.distance_to(to)<1.35:speed=0.
	elif u.target!=null and not u.target.used and u.aim==null:
		to=u.target.p
		if u.p.distance_to(to)<1.9 and visible_line(u.p,to):
			u.search+=dt
			speed=0
			if u.search>1.8-.16*difficulty:
				bot_pickup(u,u.target)
				u.target=null
				u.search=0
				u.stand=rng.randf_range(2.4,5.2)
				u.ai=0
	else:to=Vector3(3.4 if u.n%2 else -3.4,0,3)
	if u.aim!=null and units[u.aim].alive and initial>5 and u.fuel>0 and u.rest<=0. and u.role!="暴走":
		var aim=units[u.aim]
		if u.p.distance_to(aim.p)<14.1+1.5*difficulty and visible_line(feet(u),feet(aim)):
			u.dir=u.p.direction_to(aim.p)
			var rounds=u.fuel
			fire(u,feet(aim)+Vector3.UP*1.0)
			if u.fuel<rounds and aim.n==0:
				Cover.begin(self,u,aim.p)
				if Cover.advance(self,u,dt):return
			if not u.flee:
				speed=0 if u.p.distance_to(aim.p)<(4 if u.role=="猛攻" else 8) else (3.7 if u.role=="猛攻" else 2.05)
				to=aim.p
	if u.raging:speed*=1.65
	if u.stand>0 and not u.flee:speed=0
	if u.planned<=0 or to.distance_squared_to(u.last)>6:
		nav(u,to)
	while u.step<u.path.size() and u.p.distance_to(u.path[u.step])<0.31:u.step+=1
	var vec=Vector3.ZERO
	if u.step<u.path.size():vec=u.p.direction_to(u.path[u.step])
	elif u.p.distance_to(to)>0.45:vec=u.p.direction_to(to)
	if (u.aim==null or u.fuel<=0 or u.rest>0. or u.role=="暴走") and vec.length()>0.1:u.dir=vec
	move(u,vec*speed,dt)

func pose(next):
	if not grounded or slide>0.:return
	if next==1 and running and slide_cool<=0. and stance==0:
		slide=.64
		slide_cool=1.65
		stance=1
	else:stance=0 if stance==next else next

func player_step(dt):
	var control=overlay==""
	if wheel_held:
		var ready_before=wheel_open()
		wheel_time+=dt
		if not ready_before and wheel_open():
			sfx.play("open",.40)
			wheel_motion(Vector2.ZERO)
	else:aimed=player.gun!=BLADE and tactics.swap<=0. and control and reloading<=0. and casting<0 and controls.down.has("aim")
	var fore=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var right=fore.cross(Vector3.UP)
	var motion=Vector3.ZERO
	if control:
		var ix=int(controls.down.has("right"))-int(controls.down.has("left"))
		var iy=int(controls.down.has("forward"))-int(controls.down.has("back"))
		motion=(fore*iy+right*ix).normalized()
		if mobile and not touch.move.is_zero_approx():motion=right*touch.move.x-fore*touch.move.y
	running=control and stance==0 and grounded and motion.length_squared()>.1 and controls.down.has("sprint") and not aimed
	if running:momentum=motion
	slide_cool=maxf(0.,slide_cool-dt)
	if slide>0.:
		slide=maxf(0.,slide-dt)
		if slide==0.:stance=0
	var speed=6.6 if running else 4.2
	if slide>0.:
		motion=momentum
		speed=3.+slide*12.
	elif stance==2:speed=1.27
	elif stance==1:speed=2.32
	elif aimed:speed=2.65
	if casting>=0:
		if tapped or controls.down.has("fire") or running:cancel_aid()
		else:speed=minf(speed,1.75)
	if market.held>=0:speed=minf(speed,1.7)
	if search!=null:speed=0.
	# Ease both posture channels together so a crouch-to-prone transition cannot overshoot.
	duck_blend=move_toward(duck_blend,1. if stance==1 else 0.,dt*6.)
	prone_blend=move_toward(prone_blend,1. if stance==2 else 0.,dt*4.7)
	low=smoothstep(0.,1.,duck_blend)
	flat=smoothstep(0.,1.,prone_blend)
	low=minf(low,1.-flat)
	slide_pose=move_toward(slide_pose,smoothstep(.0,.20,slide),dt*8.)
	player.body.crouch=low
	player.body.prone=flat
	player.body.skid=smoothstep(0.,1.,slide_pose)
	player.dir=fore
	if search!=null and player.p.distance_to(search.p)>.16:player.dir=player.p.direction_to(search.p)
	var old=player.p
	# Keep the last few frames of a slide in the same direction until foot contact.
	var accel=36. if motion.length_squared()>.1 else 52.
	drift=drift.move_toward(motion*speed,dt*accel)
	if slide>0. or not control:drift=motion*speed
	move(player,drift,dt)
	altitude(dt)
	var desired=peek if control and slide<=0. and not running else 0.
	var error=lean-desired
	var vel=lean_speed+23.*error
	var damping=exp(-23.*dt)
	lean=desired+(error+vel*dt)*damping
	lean_speed=(lean_speed-23.*vel*dt)*damping
	if absf(lean)>.001:
		for h in [1.66-.51*low-1.12*flat,1.17-.37*low-.8*flat]:
			var root=feet(player)+Vector3.UP*h
			var edge=ray(root,root+right*signf(lean)*(.62*absf(lean)+.25))
			if not edge.is_empty():
				lean=signf(lean)*minf(absf(lean),maxf(0.,root.distance_to(edge.position)-.25)/.62)
				lean_speed=0.
	player.body.lean=lean
	var walked=player.p.distance_to(old)
	travel_m+=walked
	dist_step+=walked
	if floor_last!=storm.floor_id:
		floor_last=storm.floor_id
		log_raid("返回地面" if floor_last<0 else "进入"+ROOMS[floor_last][0],1)
	var xy=Vector2(player.p.x,player.p.z)
	if storm.floor_id<0 and xy.distance_squared_to(footprints[-1])>=1.:
		record_foot(xy)
	Acoustics.stride(self,player,walked)
	follow(dt)
	load_step(dt)
	if mag==0 and ammo>0 and market.held<0:reload_gun()
	volley_cd-=dt
	if casting<0 and control and not controls.down.has("toss") and not wheel_held and (ammo>0 or player.gun==BLADE):
		if volley>0 and volley_cd<=0.:
			fire(player,target_at_center(),true)
		elif player.cd<=0. and (tapped or (MODES[player.gun]=="连射" and controls.down.has("fire"))):
			fire(player,target_at_center())
	tapped=false
	if casting>=0:tick_aid(dt)
	nearest_pickup()
	relay.tick(dt)
	market.tick(self,dt)
	if screen!="field":return
	scan_tick(dt)
	for bin in [bag,safe_box]:
		for o in bin:
			if o.pop>0:o.pop=maxf(0.,o.pop-dt)
	update_lids(dt)
	near_gate=-1
	for j in 3:
		var active=j==exit_at or (j==2 and bus_ready())
		var col=Color("1becc1") if active else (Color("ffc55e") if j<2 else Color("ed9b73"))
		zones[j][0].albedo_color=col
		zones[j][1].albedo_color=Color(col,0.24+0.08*sin(clock*3.1))
		zones[j][2].scale.y=1+0.15*sin(clock*3)
		if player.p.distance_to(GATES[j])<3.1:near_gate=j
	if storm.event==4 and player.p.distance_to(storm.site)<3.:
		near_gate=3
	if near_gate==exit_at or (near_gate==2 and bus_ready()) or near_gate==3:
		var duration=5.0 if near_gate>=2 else 8.0
		if near_gate==2 and time_left-120+dt+0.000001<duration-player.ex:return
		player.ex+=dt
		if ceili(duration-player.ex)!=gate_ticks:
			sfx.play("tick")
			gate_ticks=ceili(duration-player.ex)
		if player.ex+0.000001>=duration:finish(true,("紧急通道" if near_gate==3 else ZNAMES[near_gate])+"撤离成功")
	else:
		player.ex=0.0
		gate_ticks=0

func run_field(dt):
	var before=time_left
	if pass_left>0.:
		pass_left=maxf(0.,pass_left-dt)
		pass_tick+=dt
		if pass_tick>=30. or pass_left<=0.:
			pass_tick=0.
			save_profile(true)
	initial+=dt
	storm.tick(dt)
	time_left=maxf(0,time_left-dt)
	if map_id:city.flight(time_left)
	if time_left<=0.000001 and not (player.ex+dt+0.000001>=8 and player.p.distance_to(GATES[exit_at])<3.1):
		time_left=0.
		finish(false,"未能及时撤离")
		return
	for pair in [[360,"校史密库  ·  黄金展柜已经解锁" if map_id else "一号棚开播  ·  黄金展柜已经解锁"],[240,"直升机抵达田径场  ·  两分钟后离开" if map_id else "转播车抵达广场  ·  两分钟后离开"],[120,ZNAMES[2]+"已离开  ·  请前往指定出口"],[60,"还剩一分钟  ·  请尽快撤离"]]:
		if before>pair[0] and time_left<=pair[0]:
			sfx.play("alert")
			tell(pair[1],3.5)
	for j in range(bearings.size()-1,-1,-1):
		bearings[j].left-=dt
		if bearings[j].left<=0:bearings.remove_at(j)
	hurt=maxf(hurt-dt,0)
	confirm_left=maxf(0.,confirm_left-dt)
	feedback=maxf(feedback-dt,0)
	hit_guard=maxf(hit_guard-dt,0.)
	gear_flash=maxf(gear_flash-dt,0.)
	for j in range(sound_mark.size()-1,-1,-1):
		sound_mark[j].time-=dt
		if sound_mark[j].time<=0:sound_mark.remove_at(j)
	for u in units:
		if not u.alive:
			if u.down>0:
				u.down-=dt
				u.body.animate(dt,0,"out")
				if u.down<=0:u.body.visible=false
			continue
		for k in ["arm","laugh","cd","recover","cool","fever"]:u[k]=maxf(0,u[k]-dt)
		if u.n==0:
			player_step(dt)
			if screen!="field":return
		else:
			var before_step=u.p
			if duel.playing:duel.step(u,dt)
			else:ai_step(u,dt)
			if u.alive:Acoustics.stride(self,u,before_step.distance_to(u.p))
		u.body.position=feet(u)
		if u.dir.length_squared()>0.01:
			u.body.rotation.y=lerp_angle(u.body.rotation.y,atan2(-u.dir.x,-u.dir.z),minf(1,dt*13))
		var anim="run" if u.speed>0.1 else "idle"
		if u.laugh>1.37:anim="laugh"
		elif u.n==0 and reloading>0.:
			u.body.reload_phase=1.-reloading/LOAD_TIME[u.gun]
			anim="reload"
		elif u.n==0 and casting>=0:anim="hold"
		elif (u.n==0 and (search!=null or relay.tuning)) or (u.n!=0 and u.search>0. and u.speed<.2):anim="search"
		elif u.healing>0.:anim="hold"
		elif u.arm>0:anim="pulse"
		u.body.fever=smoothstep(0.,.3,minf(2.-u.fever,u.fever))
		if u.n==0:u.body.tilt=pitch*.58
		elif duel.playing and u.reload:
			u.body.reload_phase=.5
			anim="reload"
		u.body.animate(dt,u.speed,anim,3.48-u.laugh if u.laugh>0. else -1.)
	tactics.update(self,dt)
	if screen=="field":tick_shots(dt)
	if screen=="field":weapon.update(self,dt)

func _physics_process(dt):
	if leaving or screen!="field" or duel.state in ["load","loaded","recover"]:return
	if duel.playing or overlay in ["","bag","map","loot","keypad"]:run_field(dt)

func _process(dt):
	if leaving or ui==null:return
	duel.tick(dt)
	clock+=dt
	note_time=maxf(note_time-dt,0)
	if overlay=="recap" and recap_play:
		recap_cursor=minf(last_recap,recap_cursor+dt*maxf(1.,last_recap/18.))
		show_incident()
		if recap_cursor>=last_recap:recap_play=false
	if screen in ["base","result"]:
		stare+=dt
		if preview_time>=0.:
			preview_time+=dt
			if preview_time>=14.12:stop_preview()
		var short=screen=="result" and victory and stare<3.05
		lobby.act(dt,preview_time,stare if short else -1.)
	# A stationary warehouse has no animation. Restore normal redraw on the first input.
	if screen=="base" and tab in ["stock","prep"] and overlay in ["","plans","batch","item_menu"] and drag.is_empty() and note_time==0.:
		idle_grid+=dt
		idle_refresh+=dt
		if idle_grid>.45 and idle_refresh<.18:return
		idle_refresh=0.
	else:idle_grid=0.
	ui.queue_redraw()

func refresh_model():
	if tab=="shop" and shop_mode==4:
		var show=armor.duplicate(true)
		show[arm_slot]=Outfit.piece(arm_slot,arm_level)
		lobby.hero.wear(show)
	else:lobby.hero.wear(armor)

func cancel_aid(reason="已取消"):
	if casting<0:return
	var name_=Outfit.MED[casting]
	casting=-1
	cast_time=0.
	tell(name_+"  ·  "+reason+"，未消耗",1.45)

func start_aid(i):
	if screen!="field" or overlay!="" or i not in [0,1]:return
	if casting>=0:
		cancel_aid()
		return
	var reason=wheel_block(i)
	if reason!="":tell(Outfit.MED[i]+"  ·  "+reason);return
	casting=i
	cast_time=0.
	volley=0
	notice=""
	sfx.play("open",.56)

func tick_aid(dt):
	cast_time+=dt
	if cast_time<Outfit.TIME[casting]:return
	var i=casting
	casting=-1
	cast_time=0.
	if i==0:
		var gain=mini(8,player.damage)
		if gain<=0:return
		treated+=gain
		player.damage-=gain
		tell("急救完成  ·  恢复 %d 格"%gain)
	else:
		var total=0
		for part in 2:
			var gear_piece=armor[part]
			var gain=mini(3 if part==0 else 5,Outfit.HP[part][gear_piece[0]]-gear_piece[1])
			total+=gain
			gear_piece[1]+=gain
		if not total:return
		player.body.wear(armor,kit)
		tell("抢修完成  ·  耐久 +%d"%total)
	aid[i]-=1
	sfx.play("heal")
	save_profile(true)

# Retain only coordinates, times and labels. The field can be freed after extraction.
func record_foot(xy):
	var now=720.-time_left
	if now-path_time[-1]<.0001:
		footprints[-1]=xy
		return
	if xy.distance_squared_to(footprints[-1])<.01 and now-path_time[-1]<.1:return
	if now-path_time[-1]>.55 and xy!=footprints[-1]:
		footprints.append(footprints[-1])
		path_time.append(now-.16)
	footprints.append(xy)
	path_time.append(now)

func log_raid(label,kind):
	if player==null or screen!="field":return
	var xy=Vector2(player.p.x,player.p.z) if storm.floor_id<0 else footprints[-1]
	record_foot(xy)
	incidents.append([720.-time_left,label,kind,xy])

func incident_index():
	for i in range(incidents.size()-1,-1,-1):
		if incidents[i][0]<=recap_cursor+.001:return i
	return 0

func show_incident():
	recap_page=int(incident_index()/6)

func edit_stack(i,buy,lv):
	if screen!="base":return
	if i==0 and not allows_ammo(difficulty,lv) and (buy or lv!=grade or carried(0)==0):
		tell(ammo_rule(difficulty));return
	qty_buy=buy
	qty_grade=lv
	qty_slot=i
	var n=carried(i) if i!=0 or lv==grade else 0
	if buy:n=60 if i==0 else (12 if i==1 else 1)
	elif n==0:n=mini(edit_total(i),60 if i==0 else (12 if i==1 else 1))
	qty_input=str(n)
	qty_replace=true
	notice=""
	panel("quantity")

func use_stored():
	if screen!="base" or not in_grid() or select_bin!="stash":return
	var obj=current_object()
	if obj==null:return
	var id=obj.id
	if id<AMMO and obj.get("locked",false):tell("请先解锁物品");return
	if id>=AMMO:
		if id>=AMMO+2 and id<SUPPLY and round_id(round_grade(id))!=id:
			tell("口径不匹配，当前枪械使用 "+BORE[CAL[gun_id]])
			return
		var i=id-SUPPLY+2 if id>=SUPPLY else int(id==AMMO+1)
		edit_stack(i,false,round_grade(id) if i==0 else grade)
	elif id>=RIG:wear_container(id)
	elif is_armor(id):equip_armor()
	elif item_gun(id)>=0:equip_trophy()
	else:tell("藏品可出售或提交收藏室")
