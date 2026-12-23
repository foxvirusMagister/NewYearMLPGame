extends RefCounted
## Reach a district in a fixture via the same two portions and three-try guarantee.

static func unlock(session: GameSession, region: StringName) -> void:
	for attempt in 3:
		if session.is_unlocked(region):
			return
		for i in 2:
			session.finish_round(session.start_round(&"table"))
		session.acknowledge_trip(session.travel(region, [&"bun", &"bun"]).id)


static func full_atlas(session: GameSession) -> void:
	for region: StringName in WorldCatalog.MAPS:
		unlock(session, region)
