extends Node

func _ready() -> void:
	print("TEST_MENU: Starting menu integration check...")
	var menu_scene: PackedScene = load("res://scenes/menu.tscn")
	if not menu_scene:
		printerr("TEST_MENU: Failed to load menu.tscn")
		get_tree().quit(1)
		return
	
	var menu: Node = menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	
	print("TEST_MENU: Menu instantiated successfully.")
	
	# 1. Verify moving 3D Plaza background exists
	if not menu._plaza is Plaza:
		printerr("TEST_MENU: Plaza background not found in menu!")
		get_tree().quit(1)
		return
	print("TEST_MENU: 3D Plaza moving background verified.")
	
	# 2. Verify BeanHero exists
	var bean: BeanHero = menu._bean_hero
	if not bean:
		printerr("TEST_MENU: BeanHero not found in menu!")
		get_tree().quit(1)
		return
	print("TEST_MENU: 3D Bean Hero verified.")
	
	# 3. Test Bean Customization
	bean.set_color("gold")
	bean.set_glasses("aviator")
	bean.set_stuff("crown")
	bean.set_expression("cool")
	if bean.color_id != "gold" or bean.glasses_id != "aviator" or bean.stuff_id != "crown":
		printerr("TEST_MENU: Bean customization setter failed!")
		get_tree().quit(1)
		return
	print("TEST_MENU: Bean customization verified.")
	
	# 4. Test Google Games sign in toggle
	var initial_signed_in := PlayGames.signed_in
	PlayGames.sign_in()
	print("TEST_MENU: PlayGames sign-in toggled to: ", PlayGames.signed_in, " player: ", PlayGames.player_name)
	
	# 5. Test opening Hero subpanel
	menu._open_hero_customization()
	if not menu._hero_panel.visible:
		printerr("TEST_MENU: Hero panel failed to open!")
		get_tree().quit(1)
		return
	menu._hero_panel.close()
	print("TEST_MENU: Hero customization panel opened & closed successfully.")
	
	# 6. Test Weapons panel touch & already-used warning
	menu._open_weapons()
	var wp: WeaponsPanel = menu._weapons_panel
	if not wp.visible:
		printerr("TEST_MENU: Weapons panel failed to open!")
		get_tree().quit(1)
		return
	
	# Test: try equipping a gun that is ALREADY in a slot (e.g. shotgun is in slot 1)
	wp._selected_slot = 0
	wp._on_weapon_clicked("shotgun")
	if not wp._toast_lbl.text.contains("ALREADY EQUIPPED"):
		printerr("TEST_MENU: Expected 'already equipped' warning for shotgun! Got: ", wp._toast_lbl.text)
		get_tree().quit(1)
		return
	if Progress.guns[0] != "rifle":
		printerr("TEST_MENU: Slot 0 was unexpectedly overwritten on warning! Got: ", Progress.guns[0])
		get_tree().quit(1)
		return
	print("TEST_MENU: Gun already used warning verified successfully.")
	
	# Test: equip a new unlocked gun (SMG with clear 3) into slot 0
	Progress.clears["3"] = true
	wp._selected_slot = 0
	wp._on_weapon_clicked("smg")
	if Progress.guns[0] != "smg":
		printerr("TEST_MENU: Equipping SMG into slot 0 failed! Got: ", Progress.guns[0])
		get_tree().quit(1)
		return
	print("TEST_MENU: Slot 0 equip SMG succeeded.")
	
	# Test: click grenade with unlocked EMP
	Progress.clears["10"] = true
	wp._on_grenade_clicked("emp")
	if Progress.grenade != "emp":
		printerr("TEST_MENU: Equipping EMP grenade failed! Got: ", Progress.grenade)
		get_tree().quit(1)
		return
	print("TEST_MENU: Tactical grenade equip succeeded.")
	
	# Test: click already equipped grenade -> gives warning
	wp._on_grenade_clicked("emp")
	if not wp._toast_lbl.text.contains("ALREADY EQUIPPED"):
		printerr("TEST_MENU: Expected 'already equipped' warning for grenade! Got: ", wp._toast_lbl.text)
		get_tree().quit(1)
		return
	print("TEST_MENU: Grenade already used warning verified successfully.")
	
	# Verify all 12 weapon/grenade SVG icons exist and are valid Texture2Ds
	for gun_id in ["rifle", "shotgun", "marksman", "smg", "burst", "lmg", "plasma", "railgun", "arc", "frag", "emp", "incendiary"]:
		var tex := UiIcons.texture("gun_" + gun_id)
		if not tex:
			printerr("TEST_MENU: Failed to load icon for gun: ", gun_id)
			get_tree().quit(1)
			return
	print("TEST_MENU: All 12 weapon/grenade SVG icons verified.")
	
	wp.close()
	print("TEST_MENU: Weapons panel opened & closed successfully.")
	
	# 7. Test Skills panel matching UI
	menu._open_skills()
	var sp: SkillsPanel = menu._skills_panel
	if not sp.visible:
		printerr("TEST_MENU: Skills panel failed to open!")
		get_tree().quit(1)
		return
	
	# Verify skills panel has active slots container and tree
	if not is_instance_valid(sp._active_slots_box) or not is_instance_valid(sp._tree):
		printerr("TEST_MENU: Skills panel missing active slots box or tree!")
		get_tree().quit(1)
		return
	print("TEST_MENU: Skills panel matching UI verified.")
	
	sp.close()
	print("TEST_MENU: Skills panel opened & closed successfully.")
	
	print("TEST_MENU: ALL CHECKS PASSED!")
	get_tree().quit(0)
