extends RefCounted
## Stable catalog IDs are shared with the Reach. Match rules live here, separate
## from practice balance. Order is part of the private match protocol.
const ROLES := ["Tank","Damage","Support"]
const ALL := [
	{"id":"CHR_KRAIT", "name":"K.R.A.I.T.O.R", "role":"Tank", "hp":260.0, "reach":4.6, "power":30.0, "hue":Color("86eaff"),
	 "spells":["KNUCKLES", "VAULT", "INTERCEPT", "BREACH", "RESCUE"], "cooldowns":[0.53, 3.5, 7.0, 6.0, 0.0], "finisher":5,
	 "tips":["Strike close. Every third hit deals bonus damage.", "Dash in your movement direction.", "Shield a nearby ally and yourself.", "Slam and knock enemies back.", "Heal and shield your nearby team."]},
	{"id":"CHR_Nyxara", "name":"Nyxara", "role":"Tank", "hp":254.0, "reach":18.0, "power":26.0, "hue":Color("c19bff"),
	 "spells":["CRESCENT", "SCREEN", "MOONWARD", "GRASP", "ECLIPSE"], "cooldowns":[0.61, 8.0, 6.0, 6.0, 0.0], "finisher":5,
	 "tips":["Fire a crescent at a visible foe.", "Raise a strong personal barrier.", "Shield the most wounded nearby ally.", "Pull a visible enemy towards you.", "Slow enemies and ward nearby allies."]},
	{"id":"CHR_Solsera", "name":"Solsera", "role":"Damage", "hp":150.0, "reach":38.0, "power":23.0, "hue":Color("ffb548"),
	 "spells":["THREAD", "STEP", "VOLLEY", "MARK", "DAYBREAK"], "cooldowns":[0.53, 4.0, 6.0, 6.0, 0.0], "finisher":5,
	 "tips":["Long range shot. Aim high for a critical hit.", "Dash and briefly gain speed.", "Strike enemies around your target.", "Expose a foe to extra damage.", "Rain light on a visible group."]},
	{"id":"CHR_Syphra", "name":"Syphra", "role":"Damage", "hp":178.0, "reach":4.2, "power":27.0, "hue":Color("ff62e7"),
	 "spells":["KHOPESH", "SONAR", "GLIDE", "TETHER", "DOMINION"], "cooldowns":[0.37, 6.0, 3.6, 5.0, 0.0], "finisher":5,
	 "tips":["Slash enemies at close range.", "Drain a foe to gain shield and silence them.", "Glide into battle with a brief ward.", "Pull a visible foe into melee.", "Shatter nearby shields and silence enemies."]},
	{"id":"CHR_Symbion", "name":"Symbion", "role":"Support", "hp":164.0, "reach":24.0, "power":19.0, "hue":Color("53ffb4"),
	 "spells":["LASH", "LINK", "SPORE", "FORGE", "FUSION"], "cooldowns":[0.59, 6.0, 7.0, 7.0, 0.0], "finisher":5,
	 "tips":["Heal a targeted ally or damage a foe.", "Regenerate your weakest nearby ally.", "Heal and cleanse nearby allies.", "Give an ally armor and extra damage.", "Heal the team and empower their attacks."]},
	{"id":"CHR_Temporis", "name":"Temporis", "role":"Support", "hp":166.0, "reach":27.0, "power":19.0, "hue":Color("7dcdff"),
	 "spells":["BEAM", "ANCHOR", "REWIND", "DILATION", "RESET"], "cooldowns":[0.52, 6.0, 7.0, 6.0, 0.0], "finisher":5,
	 "tips":["Heal a targeted ally or damage a foe.", "Shield a teammate and speed them up.", "Restore health and shorten ally cooldowns.", "Slow visible enemies around a target.", "Restore the team and refresh skills."]},
	{"id":"CHR_Murkfin", "name":"Murkfin", "role":"Tank", "hp":238.0, "reach":4.9, "power":32.0, "hue":Color("38ffe4"),
	 "spells":["FIN", "VEIL", "DRAG", "LUNGE", "MAW"], "cooldowns":[0.6, 5.0, 6.0, 6.5, 0.0], "finisher":5,
	 "tips":["Strike in close quarters.", "Dash in a protective current.", "Drag a visible enemy towards you.", "Rush forward and bite each foe once.", "Trap enemies in a pulsing undertow."]},
	{"id":"CHR_Tidebreaker", "name":"Tidebreaker", "role":"Tank", "hp":278.0, "reach":5.3, "power":39.0, "hue":Color("ff935b"),
	 "spells":["CLAW", "SHELL", "RIPTIDE", "CRASH", "BASTION"], "cooldowns":[0.76, 8.0, 6.0, 7.0, 0.0], "finisher":5,
	 "tips":["Strike at pincer range.", "Reinforce your shell.", "Pull and slow a visible enemy.", "Rush and displace enemies.", "Shield allies and churn the court."]},
	{"id":"CHR_Lockjaw", "name":"Lockjaw", "role":"Damage", "hp":173.0, "reach":4.1, "power":31.0, "hue":Color("eaff76"),
	 "spells":["BITE", "POUNCE", "REND", "RETREAT", "HUNT"], "cooldowns":[0.44, 4.0, 5.6, 5.0, 0.0], "finisher":2,
	 "tips":["Bite at short range.", "Spring forward and strike on contact.", "Wound a nearby enemy over time.", "Leap back from your aim point.", "Roar, damage nearby foes and gain speed."]},
	{"id":"CHR_Voltex", "name":"Voltex", "role":"Damage", "hp":151.0, "reach":32.0, "power":20.0, "hue":Color("a7bdff"),
	 "spells":["COIL", "SURGE", "STATIC", "GRID", "STORM"], "cooldowns":[0.55, 4.4, 6.0, 8.0, 0.0], "finisher":4,
	 "tips":["Arc to a second visible foe.", "Dash in your movement direction.", "Expose a visible enemy.", "Slow enemies in a static field.", "Storm the area around a visible enemy."]},
	{"id":"CHR_Orion", "name":"Orion", "role":"Support", "hp":174.0, "reach":27.0, "power":18.0, "hue":Color("fff0a1"),
	 "spells":["ARC", "NODE", "REPAIR", "ARRAY", "AURORA"], "cooldowns":[0.62, 7.0, 5.0, 9.0, 0.0], "finisher":4,
	 "tips":["Heal allies or fire at an enemy.", "Deploy a conduit that attacks nearby foes.", "Repair a wounded teammate.", "Pulse healing and barriers.", "Shield allies and shock approaching foes."]},
	{"id":"CHR_Noxis", "name":"Noxis", "role":"Support", "hp":166.0, "reach":23.0, "power":21.0, "hue":Color("b5ff79"),
	 "spells":["TONIC", "HEX", "MIX", "BREW", "ELIXIR"], "cooldowns":[0.58, 5.0, 6.0, 9.0, 0.0], "finisher":4,
	 "tips":["Heal allies or corrode enemies.", "Corrode the ground around a visible foe.", "Fortify an ally with a potion.", "Mix a healing and damaging pool.", "Cleanse allies and poison nearby foes."]},
]

static func column(key: String) -> Array:
	var values := []
	for kit in ALL: values.append(kit[key])
	return values

static func role_slots(role: String) -> Array[int]:
	var result: Array[int] = []
	for i in ALL.size():
		if ALL[i].role==role: result.append(i)
	return result

static func lineup(host: int, guest := -1, guest_team := 0, offset := 0) -> Array[int]:
	var picks: Array[int] = []
	for team in 2:
		for role in ROLES:
			var pool := role_slots(role)
			var pick := -1
			if team==0 and host in pool: pick = host
			elif team==guest_team and guest in pool: pick = guest
			else:
				for k in pool.size():
					var candidate := pool[(k+offset)%pool.size()]
					if candidate!=guest and candidate!=host and not picks.has(candidate):
						pick = candidate
						break
			assert(pick>=0 and not picks.has(pick))
			picks.append(pick)
	return picks
