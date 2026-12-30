class_name SceneryCatalog
extends RefCounted
## Objetos de cenário em pixel art (atlas gerado por tools/art/make_scenery.py).
##
## Os tamanhos estão em unidades de mundo e também servem para a colisão. O
## sprite de cada tipo tem a mesma proporção e é desenhado com mipmaps, para
## os objetos distantes não virarem ruído.

## Os bichos seguem a escala do carro (500 unidades de largura = ~1,8 m).
const TYPES := {
	"tree": {"w": 900.0, "h": 1800.0, "solid": true},
	"bush": {"w": 700.0, "h": 350.0, "solid": false},
	"post": {"w": 80.0, "h": 500.0, "solid": true},
	"sign_left": {"w": 700.0, "h": 800.0, "solid": true},
	"sign_right": {"w": 700.0, "h": 800.0, "solid": true},
	"rock": {"w": 600.0, "h": 400.0, "solid": true},
	"lamp": {"w": 100.0, "h": 1400.0, "solid": true},
	"tire_stack": {"w": 520.0, "h": 620.0, "solid": true, "shadow": true},
	"tire_stack_red": {"w": 520.0, "h": 620.0, "solid": true, "shadow": true},
	"shrub": {"w": 1300.0, "h": 900.0, "solid": false, "shadow": true},
	"shrub_dry": {"w": 800.0, "h": 440.0, "solid": false, "shadow": true},
	"post_blue": {"w": 80.0, "h": 500.0, "solid": true},
	"post_dark": {"w": 90.0, "h": 420.0, "solid": true},
	"tire_stack_gray": {"w": 520.0, "h": 620.0, "solid": true, "shadow": true},
	"lamp_arm": {"w": 420.0, "h": 1500.0, "solid": true},
	"post_pair": {"w": 260.0, "h": 520.0, "solid": true},
	"cone_marker": {"w": 320.0, "h": 440.0, "solid": true},
	"power_pole": {"w": 1100.0, "h": 2600.0, "hit": 110.0, "solid": true},
	# Nordeste.
	"coconut": {"w": 1200.0, "h": 2500.0, "hit": 300.0, "solid": true},
	"mandacaru": {"w": 760.0, "h": 1300.0, "solid": true, "shadow": true},
	"carnauba": {"w": 900.0, "h": 2000.0, "hit": 300.0, "solid": true},
	"house_blue": {"w": 1300.0, "h": 1250.0, "solid": true},
	"house_yellow": {"w": 1300.0, "h": 1250.0, "solid": true},
	"house_pink": {"w": 1300.0, "h": 1250.0, "solid": true},
	"parasol": {"w": 800.0, "h": 760.0, "solid": false, "shadow": true},
	"dune": {"w": 2200.0, "h": 620.0, "hit": 1500.0, "solid": false},
	"party_flags": {"w": 1700.0, "h": 1300.0, "solid": true},
	"red_rock": {"w": 900.0, "h": 700.0, "solid": true, "shadow": true},
	"donkey": {"w": 470.0, "h": 415.0, "solid": true, "shadow": true},
	"sign_animal": {"w": 460.0, "h": 860.0, "solid": true},
	"sign_rocks": {"w": 460.0, "h": 860.0, "solid": true},
	# Norte.
	"brazil_nut": {"w": 1300.0, "h": 3000.0, "hit": 260.0, "solid": true},
	"acai": {"w": 1000.0, "h": 1900.0, "hit": 300.0, "solid": true},
	"zebu": {"w": 640.0, "h": 486.0, "solid": true, "shadow": true},
	"golden_grass": {"w": 760.0, "h": 520.0, "solid": false, "shadow": true},
	"stilt_house": {"w": 1700.0, "h": 1500.0, "solid": true},
	"straw_hut": {"w": 1300.0, "h": 1150.0, "solid": true},
	"lily_pads": {"w": 1700.0, "h": 260.0, "solid": false},
	"boi_red": {"w": 1000.0, "h": 1300.0, "hit": 400.0, "solid": true},
	"boi_blue": {"w": 1000.0, "h": 1300.0, "hit": 400.0, "solid": true},
	# Centro-Oeste.
	"silo": {"w": 1200.0, "h": 2000.0, "solid": true},
	"soy": {"w": 1300.0, "h": 300.0, "solid": false},
	"harvester": {"w": 1900.0, "h": 1200.0, "solid": true, "shadow": true},
	"termite_mound": {"w": 560.0, "h": 760.0, "solid": true, "shadow": true},
	"jabiru": {"w": 220.0, "h": 395.0, "solid": true, "shadow": true},
	"caiman": {"w": 560.0, "h": 112.0, "solid": true, "shadow": true},
	"capybara": {"w": 330.0, "h": 220.0, "solid": true, "shadow": true},
	"ipe_yellow": {"w": 1300.0, "h": 1900.0, "hit": 300.0, "solid": true},
	"ipe_purple": {"w": 1300.0, "h": 1900.0, "hit": 300.0, "solid": true},
	"eucalyptus": {"w": 640.0, "h": 2700.0, "hit": 260.0, "solid": true},
	"water_slide": {"w": 1900.0, "h": 1700.0, "solid": true},
	"house_white": {"w": 1300.0, "h": 1250.0, "solid": true},
	"maned_wolf": {"w": 330.0, "h": 348.0, "solid": true, "shadow": true},
	"anteater": {"w": 560.0, "h": 290.0, "solid": true, "shadow": true},
	# Bichos de cada região (atlas "animals", de tools/art/make_animals.py).
	"goat": {"w": 330.0, "h": 309.0, "solid": true, "shadow": true},
	"armadillo": {"w": 215.0, "h": 116.0, "solid": true, "shadow": true},
	"tapir": {"w": 490.0, "h": 309.0, "solid": true, "shadow": true},
	"buffalo": {"w": 650.0, "h": 448.0, "solid": true, "shadow": true},
	"rhea": {"w": 330.0, "h": 421.0, "solid": true, "shadow": true},
	"seriema": {"w": 230.0, "h": 259.0, "solid": true, "shadow": true},
	"sheep": {"w": 330.0, "h": 258.0, "solid": true, "shadow": true},
	"horse": {"w": 600.0, "h": 512.0, "solid": true, "shadow": true},
	# Sudeste.
	"araucaria": {"w": 1500.0, "h": 2400.0, "hit": 260.0, "solid": true},
	"chalet": {"w": 1600.0, "h": 1600.0, "solid": true},
	"hydrangea": {"w": 1000.0, "h": 560.0, "solid": false, "shadow": true},
	"coffee_bush": {"w": 760.0, "h": 680.0, "solid": false, "shadow": true},
	"container_red": {"w": 1700.0, "h": 760.0, "solid": true},
	"container_blue": {"w": 1700.0, "h": 760.0, "solid": true},
	"harbor_crane": {"w": 2000.0, "h": 2900.0, "solid": true},
	"kiosk": {"w": 1400.0, "h": 1100.0, "solid": true},
	"lantern": {"w": 300.0, "h": 1200.0, "hit": 120.0, "solid": true},
	"granite_rock": {"w": 1100.0, "h": 760.0, "solid": true, "shadow": true},
	# Sul.
	"coati": {"w": 210.0, "h": 200.0, "solid": true, "shadow": true},
	"apple_tree": {"w": 1200.0, "h": 1400.0, "hit": 260.0, "solid": true, "shadow": true},
	"balloon": {"w": 1700.0, "h": 2600.0, "hit": 500.0, "solid": true, "shadow": true},
	"tall_mill": {"w": 2000.0, "h": 2500.0, "hit": 1000.0, "solid": true},
	"hereford": {"w": 610.0, "h": 422.0, "solid": true, "shadow": true},
	"basalt_rock": {"w": 1300.0, "h": 1000.0, "solid": true, "shadow": true},
	"topiary": {"w": 900.0, "h": 1000.0, "solid": true, "shadow": true},
	"christmas_tree": {"w": 1100.0, "h": 1900.0, "hit": 300.0, "solid": true, "shadow": true},
	"flower_bed": {"w": 1300.0, "h": 420.0, "solid": false, "shadow": true},
	# Ruas das cidades (veja CityStreets).
	"apartment": {"w": 1700.0, "h": 3600.0, "solid": true},
	"office_tower": {"w": 1800.0, "h": 4400.0, "solid": true},
	"shop_house": {"w": 1600.0, "h": 1750.0, "solid": true},
	"mural_building": {"w": 1700.0, "h": 3100.0, "solid": true},
	"bus_stop": {"w": 1100.0, "h": 820.0, "solid": true, "shadow": true},
	"phone_booth": {"w": 330.0, "h": 640.0, "solid": true, "shadow": true},
	"newsstand": {"w": 900.0, "h": 760.0, "solid": true, "shadow": true},
	"dumpster": {"w": 820.0, "h": 420.0, "solid": true, "shadow": true},
	"food_cart": {"w": 640.0, "h": 760.0, "solid": true, "shadow": true},
	"graffiti_wall": {"w": 1500.0, "h": 620.0, "solid": true},
	"traffic_light": {"w": 900.0, "h": 1560.0, "solid": false},
	"stray_dog": {"w": 280.0, "h": 230.0, "solid": true, "shadow": true},
	"roadwork": {"w": 580.0, "h": 360.0, "solid": true, "shadow": true},
	"warning_branch": {"w": 190.0, "h": 360.0, "solid": false},
	"manhole": {"w": 576.0, "h": 272.0, "solid": false},
	"manhole_closed": {"w": 480.0, "h": 184.0, "solid": false},
	"sign_bump": {"w": 460.0, "h": 860.0, "solid": true},
	"sign_works": {"w": 460.0, "h": 860.0, "solid": true},
	# Elementos típicos, um atlas por estado. Os que atravessam a pista (veja
	# LocalScenery) têm `gap`: o vão livre, em meias larguras para cada lado.
	# Bahia.
	"acaraje_stall": {"w": 900.0, "h": 820.0, "solid": true, "shadow": true},
	"sound_truck": {"w": 960.0, "h": 1500.0, "solid": true, "shadow": true},
	"ribbon_span_a": {"w": 5200.0, "h": 2300.0, "solid": false},
	"ribbon_span_b": {"w": 5200.0, "h": 2300.0, "solid": false},
	"townhouse_ochre": {"w": 1400.0, "h": 1720.0, "solid": true},
	"townhouse_green": {"w": 1400.0, "h": 1720.0, "solid": true},
	"river_pool": {"w": 1500.0, "h": 560.0, "solid": true},
	"cacao_tree": {"w": 1100.0, "h": 1400.0, "hit": 300.0, "solid": true, "shadow": true},
	"cacao_barge": {"w": 2100.0, "h": 1080.0, "solid": true},
	"discovery_mark": {"w": 620.0, "h": 1000.0, "solid": true, "shadow": true},
	"ribbon_fence": {"w": 1500.0, "h": 460.0, "solid": true},
	"cocoa_sacks": {"w": 1300.0, "h": 820.0, "solid": true, "shadow": true},
	"fruit_stand": {"w": 1300.0, "h": 1050.0, "solid": true, "shadow": true},
	# Pernambuco.
	"carranca": {"w": 620.0, "h": 900.0, "solid": true, "shadow": true},
	"vineyard": {"w": 1700.0, "h": 640.0, "solid": true},
	"clay_doll": {"w": 640.0, "h": 1080.0, "solid": true, "shadow": true},
	"bonfire": {"w": 620.0, "h": 760.0, "solid": true, "shadow": true},
	"giant_puppet_a": {"w": 720.0, "h": 1500.0, "hit": 400.0, "solid": true, "shadow": true},
	"giant_puppet_b": {"w": 720.0, "h": 1500.0, "hit": 400.0, "solid": true, "shadow": true},
	"shark_sign": {"w": 420.0, "h": 900.0, "hit": 120.0, "solid": true, "shadow": true},
	"umbrella_span_a": {"w": 5200.0, "h": 2300.0, "solid": false},
	"umbrella_span_b": {"w": 5200.0, "h": 2300.0, "solid": false},
	# Ceará.
	"pilgrim_truck": {"w": 1500.0, "h": 980.0, "solid": true, "shadow": true},
	"dune_buggy": {"w": 900.0, "h": 620.0, "solid": true, "shadow": true},
	"craft_stall": {"w": 1000.0, "h": 860.0, "solid": true, "shadow": true},
	"pierced_rock": {"w": 1900.0, "h": 1200.0, "solid": true},
	"kite_sail": {"w": 900.0, "h": 1900.0, "solid": false},
	"cliff_cut": {"w": 8000.0, "h": 2300.0, "gap": 1.14, "solid": false},
	"sand_bottles": {"w": 1200.0, "h": 1000.0, "solid": true, "shadow": true},
	"giant_crab": {"w": 1500.0, "h": 1000.0, "solid": true, "shadow": true},
	"lagoon_hammock": {"w": 1700.0, "h": 900.0, "solid": true},
	# Maranhão.
	"safari_truck": {"w": 1200.0, "h": 860.0, "solid": true, "shadow": true},
	"reggae_wall": {"w": 1300.0, "h": 1150.0, "solid": true, "shadow": true},
	"tile_house": {"w": 1300.0, "h": 1500.0, "solid": true},
	"babassu": {"w": 1200.0, "h": 2300.0, "hit": 300.0, "solid": true, "shadow": true},
	"rock_arch": {"w": 8000.0, "h": 3000.0, "gap": 1.16, "solid": false},
	# Tocantins.
	"cowboy": {"w": 780.0, "h": 900.0, "solid": true, "shadow": true},
	"ranch_gate": {"w": 5600.0, "h": 2300.0, "gap": 1.16, "solid": false},
	"divine_mast": {"w": 560.0, "h": 2000.0, "hit": 120.0, "solid": true, "shadow": true},
	"spring_pool": {"w": 1700.0, "h": 1100.0, "solid": false},
	"sunflower_fountain": {"w": 1000.0, "h": 1500.0, "hit": 700.0, "solid": true, "shadow": true},
	# Pará.
	"ore_wagon": {"w": 1900.0, "h": 820.0, "solid": true},
	"stuck_car": {"w": 860.0, "h": 480.0, "solid": true, "shadow": true},
	"acai_stall": {"w": 900.0, "h": 860.0, "solid": true, "shadow": true},
	"mango_tunnel": {"w": 6400.0, "h": 3000.0, "gap": 1.28, "solid": false},
	"river_dolphins": {"w": 1300.0, "h": 640.0, "solid": false},
	"carimbo_drums": {"w": 1300.0, "h": 760.0, "solid": true, "shadow": true},
	# Amazonas.
	"tricycle": {"w": 820.0, "h": 700.0, "solid": true, "shadow": true},
	"ciranda_flags": {"w": 1100.0, "h": 1500.0, "solid": true, "shadow": true},
	"cave_mouth": {"w": 1700.0, "h": 900.0, "solid": true},
	"cupuacu": {"w": 1000.0, "h": 1500.0, "hit": 300.0, "solid": true, "shadow": true},
	"river_boat": {"w": 2000.0, "h": 1250.0, "solid": true},
	"boi_gate": {"w": 5600.0, "h": 2700.0, "gap": 1.12, "solid": false},
	# Mato Grosso.
	"grain_truck": {"w": 2000.0, "h": 1050.0, "solid": true, "shadow": true},
	"jaguar": {"w": 900.0, "h": 520.0, "solid": true},
	"pantanal_gate": {"w": 5600.0, "h": 2500.0, "gap": 1.09, "solid": false},
	"red_cliff": {"w": 2600.0, "h": 2100.0, "solid": true},
	"center_obelisk": {"w": 640.0, "h": 2200.0, "solid": true, "shadow": true},
	"street_thermometer": {"w": 420.0, "h": 1250.0, "hit": 120.0, "solid": true, "shadow": true},
	# Mato Grosso do Sul.
	"log_truck": {"w": 2000.0, "h": 1050.0, "solid": true, "shadow": true},
	"log_pile": {"w": 1300.0, "h": 560.0, "solid": true, "shadow": true},
	"saint_float": {"w": 900.0, "h": 1050.0, "solid": true, "shadow": true},
	"fish_fountain": {"w": 1100.0, "h": 1150.0, "solid": true, "shadow": true},
	"macaw_palm": {"w": 760.0, "h": 1700.0, "hit": 300.0, "solid": true, "shadow": true},
	"ipe_tunnel": {"w": 6400.0, "h": 3000.0, "gap": 1.28, "solid": false},
	# Goiás.
	"alien_doll": {"w": 420.0, "h": 760.0, "solid": true, "shadow": true},
	"ufo_gate": {"w": 5600.0, "h": 2900.0, "gap": 1.17, "solid": false},
	"steam_pool": {"w": 1600.0, "h": 760.0, "solid": false},
	"masked_rider": {"w": 820.0, "h": 1000.0, "solid": true, "shadow": true},
	"snack_trailer": {"w": 1300.0, "h": 900.0, "solid": true, "shadow": true},
	# Minas Gerais.
	"cheese_stall": {"w": 1000.0, "h": 860.0, "solid": true, "shadow": true},
	"music_house": {"w": 1400.0, "h": 1760.0, "solid": true},
	"blue_walkway": {"w": 7000.0, "h": 3200.0, "gap": 1.17, "solid": false},
	"stone_fountain": {"w": 1200.0, "h": 1000.0, "solid": true, "shadow": true},
	"flower_carpet": {"w": 900.0, "h": 760.0, "solid": true, "shadow": true},
	"pointed_obelisk": {"w": 560.0, "h": 2300.0, "solid": true, "shadow": true},
	"bar_tables": {"w": 1100.0, "h": 760.0, "solid": true, "shadow": true},
	"rock_cascade": {"w": 1700.0, "h": 1150.0, "solid": true},
	# Rio de Janeiro.
	"beach_stairs": {"w": 1700.0, "h": 1300.0, "solid": true},
	"colonial_house": {"w": 1300.0, "h": 1050.0, "solid": true},
	"early_plane": {"w": 1700.0, "h": 1050.0, "solid": true, "shadow": true},
	"white_arches": {"w": 8000.0, "h": 3600.0, "gap": 1.16, "solid": false},
	"salt_piles": {"w": 1500.0, "h": 620.0, "solid": true},
	"cachaca_barrels": {"w": 1400.0, "h": 860.0, "solid": true, "shadow": true},
	# São Paulo.
	"chairlift": {"w": 5600.0, "h": 2600.0, "gap": 1.27, "solid": false},
	"steam_train": {"w": 2200.0, "h": 1000.0, "solid": true},
	"leaning_building": {"w": 1500.0, "h": 2800.0, "solid": true},
	"sea_wall": {"w": 1500.0, "h": 420.0, "solid": true},
	"lantern_post": {"w": 460.0, "h": 1500.0, "hit": 120.0, "solid": true, "shadow": true},
	"red_gate": {"w": 5600.0, "h": 2700.0, "gap": 1.1, "solid": false},
	# Paraná.
	"border_obelisk": {"w": 620.0, "h": 1700.0, "solid": true, "shadow": true},
	"red_phone_box": {"w": 420.0, "h": 980.0, "solid": true, "shadow": true},
	"iron_bridge": {"w": 8000.0, "h": 3600.0, "gap": 1.44, "solid": false},
	"tube_station": {"w": 1700.0, "h": 860.0, "solid": true, "shadow": true},
	"red_bus": {"w": 2600.0, "h": 860.0, "solid": true, "shadow": true},
	# Santa Catarina.
	"pirate_ship": {"w": 2000.0, "h": 1900.0, "solid": true},
	"stone_tower": {"w": 900.0, "h": 1700.0, "solid": true},
	"apple_crates": {"w": 900.0, "h": 560.0, "solid": true, "shadow": true},
	"royal_palm": {"w": 1000.0, "h": 3000.0, "hit": 260.0, "solid": true, "shadow": true},
	"timber_gate": {"w": 6000.0, "h": 3100.0, "gap": 1.11, "solid": false},
	"papaya_ox": {"w": 760.0, "h": 780.0, "solid": true, "shadow": true},
	"surfboard_rack": {"w": 1300.0, "h": 1100.0, "solid": true, "shadow": true},
	# Rio Grande do Sul.
	"balloon_filling": {"w": 2000.0, "h": 1150.0, "solid": true, "shadow": true},
	"sweets_window": {"w": 1300.0, "h": 1050.0, "solid": true, "shadow": true},
	"swan_boats": {"w": 1500.0, "h": 720.0, "solid": false},
	"stone_gate": {"w": 6000.0, "h": 3100.0, "gap": 1.12, "solid": false},
	"green_tunnel": {"w": 6400.0, "h": 3000.0, "gap": 1.28, "solid": false},
	# Marcos: um por cidade, uma vez por volta (`landmarks` da corrida).
	"stone_market": {"w": 2300.0, "h": 1350.0, "solid": true},
	"cacao_palace": {"w": 2000.0, "h": 1750.0, "solid": true},
	"goat_statue": {"w": 1500.0, "h": 1750.0, "solid": true, "shadow": true},
	"giant_couscous": {"w": 1500.0, "h": 1650.0, "solid": true, "shadow": true},
	"dome_tower": {"w": 1500.0, "h": 2700.0, "solid": true},
	"cordel_stall": {"w": 1500.0, "h": 1150.0, "solid": true, "shadow": true},
	"old_lighthouse": {"w": 1300.0, "h": 2500.0, "solid": true, "shadow": true},
	"buriti_craft_hut": {"w": 1700.0, "h": 1300.0, "solid": true, "shadow": true},
	"gargoyle_fountain": {"w": 2300.0, "h": 1500.0, "solid": true},
	"babassu_shed": {"w": 1900.0, "h": 1250.0, "solid": true, "shadow": true},
	"filigree_workshop": {"w": 1700.0, "h": 1500.0, "solid": true},
	"golden_grass_shop": {"w": 1700.0, "h": 1300.0, "solid": true, "shadow": true},
	"nut_monument": {"w": 1500.0, "h": 1350.0, "solid": true, "shadow": true},
	"iron_lighthouse": {"w": 1100.0, "h": 2700.0, "solid": true, "shadow": true},
	"jade_frog": {"w": 1400.0, "h": 1450.0, "solid": true, "shadow": true},
	"fiber_racks": {"w": 2300.0, "h": 1150.0, "solid": true},
	"orange_bird": {"w": 1300.0, "h": 1650.0, "solid": true, "shadow": true},
	"iron_market": {"w": 2500.0, "h": 1550.0, "solid": true},
	"crop_duster": {"w": 2300.0, "h": 1000.0, "solid": true, "shadow": true},
	"mushroom_rock": {"w": 1900.0, "h": 1750.0, "solid": true},
	"deco_clock": {"w": 900.0, "h": 1900.0, "solid": true, "shadow": true},
	"river_fort": {"w": 2300.0, "h": 1050.0, "solid": true},
	"giant_bucket": {"w": 1500.0, "h": 2100.0, "solid": true},
	"deco_cinema": {"w": 1500.0, "h": 1550.0, "solid": true},
	"deco_clock_tower": {"w": 1000.0, "h": 2600.0, "solid": true, "shadow": true},
	"canyon_lookout": {"w": 2200.0, "h": 1900.0, "solid": true},
	"gold_mine": {"w": 1900.0, "h": 1250.0, "solid": true},
	"salt_windmill": {"w": 1700.0, "h": 2300.0, "solid": true, "shadow": true},
	"horse_cart": {"w": 1900.0, "h": 1050.0, "solid": true, "shadow": true},
	"water_tower": {"w": 1400.0, "h": 2700.0, "solid": true, "shadow": true},
	"open_tram": {"w": 2300.0, "h": 1150.0, "solid": true, "shadow": true},
	"coffee_cup": {"w": 1700.0, "h": 1500.0, "solid": true, "shadow": true},
	"book_lighthouse": {"w": 1700.0, "h": 2300.0, "solid": true, "shadow": true},
	"giant_oyster": {"w": 1700.0, "h": 1250.0, "solid": true, "shadow": true},
	"swing_bridge": {"w": 2600.0, "h": 1350.0, "solid": true},
	"iron_fountain": {"w": 1500.0, "h": 1850.0, "solid": true, "shadow": true},
	# Plantas de cada bioma e poste de estrada (atlas "flora").
	"buriti": {"w": 1300.0, "h": 2300.0, "hit": 220.0, "solid": true},
	"jeriva": {"w": 1200.0, "h": 2300.0, "hit": 200.0, "solid": true},
	"cerrado_tree": {"w": 1300.0, "h": 1250.0, "hit": 300.0, "solid": true, "shadow": true},
	"embauba": {"w": 1200.0, "h": 2200.0, "hit": 200.0, "solid": true},
	"samauma": {"w": 2300.0, "h": 3300.0, "hit": 1100.0, "solid": true},
	"manaca": {"w": 1050.0, "h": 1350.0, "hit": 260.0, "solid": true, "shadow": true},
	"banana_tree": {"w": 1100.0, "h": 1200.0, "hit": 600.0, "solid": true, "shadow": true},
	"flamboyant": {"w": 1800.0, "h": 1450.0, "hit": 300.0, "solid": true, "shadow": true},
	"umbu_tree": {"w": 1600.0, "h": 1050.0, "hit": 340.0, "solid": true, "shadow": true},
	"fig_tree": {"w": 2000.0, "h": 1500.0, "hit": 640.0, "solid": true, "shadow": true},
	"crown_cactus": {"w": 420.0, "h": 420.0, "solid": true, "shadow": true},
	"rural_pole": {"w": 760.0, "h": 2600.0, "hit": 80.0, "solid": true},
	"sign_crossing": {"w": 460.0, "h": 860.0, "solid": true},
	# Largados na pista (veja RoadDebris), barreira caída e pombas (veja Pigeons).
	"tire_scrap": {"w": 440.0, "h": 130.0, "solid": false},
	"fallen_branch": {"w": 900.0, "h": 340.0, "solid": false, "shadow": true},
	"traffic_cone": {"w": 230.0, "h": 330.0, "solid": false, "shadow": true},
	"market_crate": {"w": 360.0, "h": 250.0, "solid": false, "shadow": true},
	"old_sofa": {"w": 680.0, "h": 358.0, "solid": true, "shadow": true},
	"landslide": {"w": 1500.0, "h": 520.0, "solid": false},
	"pigeon": {"w": 190.0, "h": 160.0, "solid": false},
	# Pedestres (veja RoadCrossing).
	"ped_fan": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
	"ped_dress": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
	"ped_student": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
	"ped_office": {"w": 360.0, "h": 500.0, "solid": false, "shadow": true},
}

const ATLAS_PATH := "res://assets/sprites/scenery.png"
## Atlas do que é típico de cada estado, carregado só quando a corrida usa.
const TYPICAL_PATH := "res://assets/sprites/typical/%s.png"
const REGIONS_PATH := "res://data/scenery_sprites.json"
const ANIMALS_PATH := "res://data/animal_sprites.json"
const GAP_WALL := 0.6  ## Largura do que ladeia uma passagem, em meias larguras.
const LAMP_LIGHT := Color("ffe9a0")
## Luminária do poste de energia, em frações do sprite a partir do centro e do topo.
const POLE_LAMP := Rect2(-0.47, 0.235, 0.15, 0.012)

static var _regions := {}
static var _atlas_of := {}  ## tipo -> estado ("" = atlas comum).
static var _atlases := {}  ## estado -> [desenhos, silhuetas].


## Largura de colisão (`hit`, se for menor que o desenho) em meias larguras de
## pista (mesma unidade de x do carro).
static func width_in_road_units(type: String) -> float:
	var info: Dictionary = TYPES.get(type, {"w": 0.0})
	return info.get("hit", info.w) / Track.ROAD_WIDTH


static func is_solid(type: String) -> bool:
	return TYPES.get(type, {"solid": false}).solid


## Só o desenho, centrado na origem de [param ci] (para o que gira no ar).
static func draw_plain(ci: CanvasItem, type: String, k: float) -> void:
	var texture: Texture2D = _atlas(atlas_of(type))[0]
	var size := Vector2(TYPES[type].w, TYPES[type].h) * k
	var tint := Color.WHITE.darkened(Tint.amount * 0.6)
	ci.draw_texture_rect_region(texture, Rect2(-size / 2.0, size), _regions[type], tint)


## Meio e largura (em meias larguras) do que um carro em [param x] pode bater em
## [param obj]; largura 0 = nada. Uma passagem é sólida fora do vão dela.
static func hit_span(obj: Dictionary, x: float) -> Vector2:
	if obj.type in ShyAnimals.KINDS:
		return Vector2.ZERO  # Foge antes.
	var info: Dictionary = TYPES.get(obj.type, {})
	if info.has("gap"):
		var side := 1.0 if x >= 0.0 else -1.0
		return Vector2(side * (info.gap + GAP_WALL / 2.0), GAP_WALL)
	if obj.has("hit"):  # Largura própria (veja Ambulance).
		return Vector2(obj.offset, obj.hit)
	if not is_solid(obj.type):
		return Vector2.ZERO
	return Vector2(obj.offset, width_in_road_units(obj.type))


## Desenha o objeto [param type] com a base centrada em ([param cx], [param bottom]).
## [param k] converte unidades de mundo em pixels nessa distância.
## [param flip] espelha o desenho (postes à esquerda, com o braço para a pista).
## [param pose] é outro desenho do mesmo objeto e tamanho, como um quadro do
## passo de um bicho (veja [method RoadHazard.pose]); "" = o normal.
static func draw(
	ci: CanvasItem, type: String, cx: float, bottom: float, k: float, flip := false, pose := ""
) -> void:
	if not TYPES.has(type):
		return
	var w: float = TYPES[type].w * k
	var h: float = TYPES[type].h * k
	if w < 0.5 or h < 0.5:
		return
	var atlas := _atlas(atlas_of(type))
	if ci.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS:
		ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var dest := Rect2(cx - w / 2.0, bottom - h, w, h)
	if TYPES[type].get("shadow", false) and w >= 3.0:
		draw_shadow(ci, cx, bottom, w)
	if flip:
		dest.size.x = -w  # Largura negativa espelha sem mudar o lugar.
	var src: Rect2 = _regions.get(pose, _regions[type])
	stamp(ci, atlas, dest, src)
	# Luzes ficam acesas mesmo na neblina e na noite.
	match type:
		"lamp":
			ci.draw_rect(
				Rect2(cx - w * 2.0, dest.position.y, w * 4.0, h * 0.04), Tint.of(Color("3d3d46"))
			)
			var lamp := Rect2(cx - w * 2.0, dest.position.y + h * 0.04, w * 1.5, h * 0.03)
			if Tint.night > 0.05:
				_lamp_glow(ci, lamp, bottom, w, Tint.night)
			ci.draw_rect(lamp, LAMP_LIGHT)
		"power_pole":
			_draw_pole_lamp(ci, cx, bottom, w, h, flip)


## Um pedaço de [param sheet] (veja [method load_sheet]) com a neblina e a noite por cima.
static func stamp(ci: CanvasItem, sheet: Array, dest: Rect2, src: Rect2) -> void:
	ci.draw_texture_rect_region(sheet[0], dest, src)
	if Tint.amount > 0.0:
		var fog := Tint.color
		fog.a = CarSprite.safe_alpha(Tint.amount)
		ci.draw_texture_rect_region(sheet[1], dest, src, fog)


## Sombra oval no chão, um pouco deslocada para a direita (luz da esquerda).
static func draw_shadow(ci: CanvasItem, cx: float, bottom: float, w: float) -> void:
	var pts := PackedVector2Array()
	var rx := w * 0.62
	var ry := maxf(1.0, w * 0.09)
	var c := Vector2(cx + w * 0.12, bottom - ry * 0.3)
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, Color(0.02, 0.08, 0.03, 0.28))


## Cone de luz do poste até o chão e halo em volta da lâmpada (à noite).
static func _lamp_glow(ci: CanvasItem, lamp: Rect2, ground: float, w: float, level: float) -> void:
	var c := lamp.get_center()
	var spread := w * 7.0
	var cone := Color(1.0, 0.9, 0.6, 0.16 * level)
	(
		ci
		. draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(lamp.position.x, lamp.end.y),
					Vector2(lamp.end.x, lamp.end.y),
					Vector2(c.x + spread, ground),
					Vector2(c.x - spread, ground),
				]
			),
			cone
		)
	)
	var halo := Color(1.0, 0.92, 0.65, 0.3 * level)
	ci.draw_rect(lamp.grow(maxf(1.0, w * 0.8)), halo)


## Luminária do poste de energia: apagada de dia; à noite, facho e halo.
static func _draw_pole_lamp(
	ci: CanvasItem, cx: float, bottom: float, w: float, h: float, flip: bool
) -> void:
	var lamp := Rect2(
		cx + POLE_LAMP.position.x * w,
		bottom - h + POLE_LAMP.position.y * h,
		POLE_LAMP.size.x * w,
		maxf(1.0, POLE_LAMP.size.y * h)
	)
	if flip:
		lamp.position.x = 2.0 * cx - lamp.end.x
	var level := Tint.night * Tint.lamp
	if level <= 0.05:
		return
	var foot := w * 0.75
	var c := lamp.get_center()
	var top := Color(1.0, 0.88, 0.58, 0.24 * level)
	var end := Color(1.0, 0.88, 0.58, 0.03 * level)
	(
		ci
		. draw_polygon(
			PackedVector2Array(
				[
					Vector2(lamp.position.x, lamp.end.y),
					lamp.end,
					Vector2(c.x + foot, bottom),
					Vector2(c.x - foot, bottom),
				]
			),
			PackedColorArray([top, top, end, end])
		)
	)
	for i in 2:
		var grow := maxf(1.0, w * 0.035 * (i + 1))
		ci.draw_rect(lamp.grow(grow), Color(1.0, 0.9, 0.62, 0.26 * level))
	ci.draw_rect(lamp, Color(LAMP_LIGHT, CarSprite.safe_alpha(level)))


## Estado do atlas de [param type] ("" = o comum).
static func atlas_of(type: String) -> String:
	if _regions.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REGIONS_PATH))
		data.merge(JSON.parse_string(FileAccess.get_file_as_string(ANIMALS_PATH)))
		for key: String in data:
			var r: Array = data[key]
			_regions[key] = Rect2(r[0], r[1], r[2], r[3])
			if r.size() > 4:
				_atlas_of[key] = r[4]
	return _atlas_of.get(type, "")


## Carrega os atlas que [param track] usa, para não travar no meio da corrida, e
## solta os dos outros estados.
static func prepare(track: Track) -> void:
	FinishGate.prepare(track.state)
	var needed := {"": true}
	for seg in track.segments:
		for obj in seg.scenery:
			needed[atlas_of(obj.type)] = true
	for item in track.hazards:
		needed[atlas_of(item.kind)] = true
	for id: String in _atlases.keys():
		if not needed.has(id):
			_atlases.erase(id)
	for id: String in needed:
		_atlas(id)


static func _atlas(id: String) -> Array:
	if not _atlases.has(id):
		_atlases[id] = load_sheet(ATLAS_PATH if id == "" else TYPICAL_PATH % id)
	return _atlases[id]


## Folha de desenhos com mipmaps e a silhueta branca dela, para a neblina.
static func load_sheet(path: String) -> Array:
	var img := (load(path) as Texture2D).get_image()
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var area := Rect2i(Vector2i.ZERO, img.get_size())
	var white := Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	var mask := Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	mask.fill(Color(1, 1, 1, 0))
	mask.blit_rect_mask(white, img, area, Vector2i.ZERO)
	img.generate_mipmaps()
	mask.generate_mipmaps()
	return [ImageTexture.create_from_image(img), ImageTexture.create_from_image(mask)]
