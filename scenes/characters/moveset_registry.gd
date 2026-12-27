class_name MovesetRegistry
extends RefCounted

static func get_data(char_id: String) -> Dictionary:
	match char_id:
		"sukuna":
			return {
				"display_name": "RYOMEN SUKUNA",
				"aura_color": Color(1.0, 0.12, 0.26),
				"jacket_color": Color(0.92, 0.9, 0.87),
				"hair_color": Color(0.95, 0.61, 0.66),
				"max_hp": 120.0,
				"move_speed": 9.8,
				"labels": ["Dismantle", "Fuga (Flame)", "Cleave", "Shrine Counter"],
				"m1_damage": [7.0, 7.0, 8.0, 13.0],
				"m1_range": 3.6,
				"m1_lunge": 9.0,
				"skill_cd": [5.0, 7.5, 5.8, 7.5],
				"skill_range": [5.0, 6.2, 4.0, 3.6],
				"skill_damage": [9.0, 26.0, 16.0, 22.0]
			}
		"gono":
			return {
				"display_name": "GONO (LIMITLESS)",
				"aura_color": Color(0.66, 0.33, 0.97),
				"jacket_color": Color(0.12, 0.06, 0.22),
				"hair_color": Color(0.91, 0.84, 1.0),
				"max_hp": 110.0,
				"move_speed": 10.4,
				"labels": ["Limitless Rush", "Void Burst", "Black Flash", "Infinity Guard"],
				"m1_damage": [6.5, 6.5, 7.5, 12.5],
				"m1_range": 4.0,
				"m1_lunge": 11.5,
				"skill_cd": [4.8, 6.8, 5.4, 7.0],
				"skill_range": [5.8, 6.8, 4.2, 3.8],
				"skill_damage": [9.5, 25.0, 17.0, 21.0]
			}
		_:
			return {
				"display_name": "YUJI ITADORI",
				"aura_color": Color(0.0, 0.94, 1.0),
				"jacket_color": Color(0.09, 0.11, 0.18),
				"hair_color": Color(1.0, 0.62, 0.69),
				"max_hp": 100.0,
				"move_speed": 9.4,
				"labels": ["Cursed Strikes", "Crushing Blow", "Divergent Fist", "Manji Kick"],
				"m1_damage": [6.0, 6.0, 6.5, 11.0],
				"m1_range": 3.2,
				"m1_lunge": 7.8,
				"skill_cd": [5.5, 7.0, 6.0, 8.0],
				"skill_range": [3.8, 4.8, 3.8, 3.5],
				"skill_damage": [8.0, 20.0, 15.0, 18.0]
			}
