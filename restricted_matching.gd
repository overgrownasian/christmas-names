extends RefCounted

static func draw(choices: Array[Array], previous: Array[int]) -> Array[int]:
	for recipients in choices:
		recipients.shuffle()
	var givers: Array[int] = []
	for i in range(choices.size()):
		givers.append(i)
	givers.shuffle()

	var matches := find_matches(choices, givers)
	if not matches.is_empty() and matches == previous:
		# Any different complete draw must omit at least one previous pairing.
		for giver in givers:
			var alternative := find_matches(choices, givers, giver, previous[giver])
			if not alternative.is_empty():
				return alternative
	return matches

static func find_matches(
	choices: Array[Array], givers: Array[int], skipped_giver := -1, skipped_recipient := -1
) -> Array[int]:
	var assigned_givers: Array[int] = []
	assigned_givers.resize(choices.size())
	assigned_givers.fill(-1)

	for giver in givers:
		var visited := PackedByteArray()
		visited.resize(choices.size())
		if not assign(giver, choices, assigned_givers, visited, skipped_giver, skipped_recipient):
			return []

	var recipients: Array[int] = []
	recipients.resize(choices.size())
	for recipient in range(assigned_givers.size()):
		recipients[assigned_givers[recipient]] = recipient
	return recipients

static func assign(
	giver: int, choices: Array[Array], assigned_givers: Array[int], visited: PackedByteArray,
	skipped_giver: int, skipped_recipient: int
) -> bool:
	for recipient: int in choices[giver]:
		if visited[recipient] or (giver == skipped_giver and recipient == skipped_recipient):
			continue
		visited[recipient] = 1
		var other_giver := assigned_givers[recipient]
		if other_giver == -1 or assign(other_giver, choices, assigned_givers, visited, skipped_giver, skipped_recipient):
			assigned_givers[recipient] = giver
			return true
	return false
