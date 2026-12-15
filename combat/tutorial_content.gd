extends RefCounted
## Brief first-use lessons; mechanics and exact numbers remain in skill descriptions.
static func card(title: String, body: String, demo: String, heroes: int = 1) -> Dictionary:
	return {"title": title, "body": body, "demo": demo, "heroes": heroes}

static func encounter(stage: int) -> Array[Dictionary]:
	match stage:
		1:
			return [
				card("Meet Rowan", "Rowan fights with guitar. Choose Skills, then Downstroke: a free attack.", "battle"),
				card("Pick, then play", "Play Rowan's rhythm when he acts. Better timing makes his attack stronger. Aim for 100% for a Perfect bonus.", "guitar"),
				card("Watch your health", "HP is health. Use an HP Potion from Items when Rowan is hurt. You have two. Esc pauses the game.", "health")]
		2:
			return [
				card("Lyra joins Rowan", "Lyra plays piano. Spark is her basic magic attack. Choose a move for both heroes each round.", "party", 2),
				card("Rowan learns Iron Chorus", "Iron Chorus shields the party. It costs MP energy; basic attacks are free. Read skill descriptions when choosing a move.", "shield", 2),
				card("Watch for thorn marks", "Thorn marks make Vesper's big attack hurt more. An HP Potion removes them. Shields can prevent new marks.", "thorn", 2)]
		3:
			return [
				card("Maro joins the party", "Drumstrike attacks. Rallying Beat restores party MP and helps allies act sooner. Choose a move for all three heroes.", "rally", 3),
				card("New skills", "Rowan's Rending Riff is a stronger attack. Lyra's Mending Chord heals one ally. Skill descriptions explain their bonuses.", "heal", 3),
				card("Watch the burning crown", "Raise the Pyre warns of a big attack next turn. Use Iron Chorus to protect the party. Save MP for shields and healing.", "charge", 3)]
		_:
			return [
				card("Your full skill set", "All skills are unlocked. Lyra gains Flame Sonata; Maro gains Thunder Roll. Both hit hard. Guard / Recover reduces damage and restores MP.", "guard", 3),
				card("Build a Joint Finale", "Spend 30 MP across the team to fill the joint meter. Rowan can use Joint Finale when everyone is standing. Play guitar, piano, then drums.", "joint", 3),
				card("Death Warrant", "A huge party attack is coming next. Use Guard or Iron Chorus. A Perfect Thunder Roll can delay the enemy.", "charge", 3)]

static func instrument(mode: String, shell: Node, mask: int) -> Array[Dictionary]:
	match mode:
		"guitar":
			var keys: Array[String] = []
			for lane in range(3):
				if mask & (1 << lane): keys.append(shell.key_name("guitar_%d" % (lane + 1)))
			var page := card("Rowan's guitar", "Hold %s. At the white line, strum down with %s or up with %s. Keep the lit keys held." % [" + ".join(keys), shell.key_name("strum_down"), shell.key_name("strum_up")], "guitar")
			page.mask = mask
			return [page]
		"piano":
			return [card("Lyra's piano", "Use %s from left to right. Press the key below a note when it reaches the white line." % " / ".join(shell.lane_names("piano")), "piano")]
		_:
			return [card("Maro's drums", "Aim inside the gold circle. When both rings meet, click or press %s / %s. Follow the numbered circles in order." % [shell.key_name("circle_1"), shell.key_name("circle_2")], "timpani")]

static func piano_holds() -> Array[Dictionary]:
	return [card("Chords and long notes", "Same row: press both keys together. Long tail: keep holding until the tail reaches the line.", "holds")]

static func music_statuses(stage: int = 3) -> Array[Dictionary]:
	if stage == 2:
		return [card("A calmer rhythm", "Iron Chorus also gives Adagio: more time to read notes. Hit times stay on the music. Its counter counts performances left.", "effects")]
	return [
		card("Music effects", "Adagio gives more reading time; Presto gives less. Fogged Score dims distant notes. Tone Deaf muffles audio. Hit times stay on the music.", "effects"),
		card("Clear the noise", "HP Potions clear bad music effects. Mending Chord also grants Clarity to block new ones. Counters show performances left, not rounds.", "heal", 3)]
