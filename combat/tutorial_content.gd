extends RefCounted
## Keep explanations short and concrete; live key names follow the player's bindings.
static func encounter(stage: int) -> Array[Dictionary]:
	if stage == 1:
		return [
			{"title": "Meet Rowan and Lyra", "body": "Rowan plays guitar. Lyra plays piano.\n\nChoose Skills, then pick a move for each hero."},
			{"title": "Pick, then play", "body": "After both heroes have a move, they take turns with the enemy.\n\nPlay along with the music when it is your hero's turn. Better timing makes the move stronger."},
			{"title": "Watch your health", "body": "HP is health. If both heroes run out, you lose.\n\nChoose Items and use an HP Potion when someone is hurt. Press Esc whenever you need a break."}]
	return [
		{"title": "Maro joins the party", "body": "Maro plays the drums. Now pick a move for all three heroes.\n\nEach hero also has a new support move. Stronger attacks will unlock in later areas."},
		{"title": "Your new support moves", "body": "Iron Chorus protects everyone. Mending Chord heals one hero. Rallying Beat restores energy and helps the team act sooner.\n\nSupport moves use blue MP. Basic moves use none."},
		{"title": "Watch for thorn marks", "body": "Vesper can leave a thorn mark on a hero. Her big thorn attack hurts marked heroes more.\n\nUse Lyra's Mending Chord or an HP Potion to remove the mark."}]

static func instrument(mode: String, shell: Node, mask: int) -> Array[Dictionary]:
	match mode:
		"guitar":
			var keys: Array[String] = []
			for lane in range(3):
				if mask & (1 << lane):
					keys.append(shell.key_name("guitar_%d" % (lane + 1)))
			return [{"title": "Rowan's guitar", "body": "Hold the lit keys: %s.\n\nWhen an arrow reaches the white line, press %s for a down arrow or %s for an up arrow.\n\nKeep the lit keys held while you strum." % [" + ".join(keys), shell.key_name("strum_down"), shell.key_name("strum_up")]}]
		"piano":
			return [{"title": "Lyra's piano", "body": "Use %s, from left to right.\n\nWhen a note reaches the white line, press the key below it.\n\nWatch the notes and follow the music." % " / ".join(shell.lane_names("piano"))}]
		_:
			return [{"title": "Maro's drums", "body": "Move your mouse onto the gold circle.\n\nClick when the shrinking ring touches the circle's edge. Follow the numbered circles in order.\n\nYou can also press %s or %s while aiming." % [shell.key_name("circle_1"), shell.key_name("circle_2")]}]

static func piano_holds() -> Array[Dictionary]:
	return [{"title": "Two notes and long notes", "body": "If two notes reach the line together, press both keys.\n\nFor a long note, keep its key held until the tail reaches the line."}]
