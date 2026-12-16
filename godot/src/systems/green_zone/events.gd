## Port of src/systems/greenZone/events.ts
## The Green Zone walk's gameplay events (positions in grid space), sent through an Emitter (core/util/emitter.gd).
##
## (The TS module holds only types, `At` and `GameEvents`: nothing of it exists at run time. Here an event type is the
## String the TS's `emit` names (`events.emit("treat", ...)`), its payload a Dictionary with the TS's keys, camelCase as
## in the TS (`{"x": gx, "y": gy, "score": s}`), built by the emitter in the order its TS object literal lists them.
## An optional key the TS leaves undefined (score's `label`) is "". `PAYLOAD_KEYS` below lists every event and its keys
## in the interface's order (`At`'s x and y first), as documentation the tests may read; the game never reads it.
## An `At` is a position in grid space: the keys "x" and "y" (floats).)
class_name Events
extends RefCounted

## Gameplay events (positions in grid space), `GameEvents`: each event's payload keys, in the interface's order.
## - treat: At & { score }.
## - digestWarning: At.
## - poop: At & { surface: "low" | "medium" | "heavy" }.
## - pee: At & { marking: bool, radius, score }.
## - peeEmpty: At.
## - tired: At. Ran out of energy: no running until it recovers.
## - poopCleaned: At & { score }.
## - drink: At.
## - splash: At. Zampanò steps into a puddle.
## - lifeLost: At & { lives }.
## - gameOver: At.
## - levelComplete: At.
## - cat: At & { coins, score }.
## - ballSpawn: At.
## - fetch: At & { penalty }.
## - bark: At & { dir: String }.
## - barkHit: At & { hits }.
## - bump: At.
## - pollutionSurge: At & { radius, tiles }. A progress-triggered patch of the park has just become polluted.
## - attackStart: { intensity }.
## - attackEnd: {} (the TS's Record<string, never>: an empty Dictionary).
## - bagnaskizFled: At & { score }.
## - ambushVoice: At & { text, who, loud }. The band's ambush (systems/green_zone/ambush.gd): a voice from off-screen,
##   from its speaker's side (loud 0..1).
## - ambushNow: At & { text, who }. The leader's shout (NOW!).
## - ambushJump: At.
## - ambushScare: At. Zampanò frozen with fright.
## - ambushBark: At & { who }.
## - bandFlinch: At & { who }. His bark-back reached a band member: pushed off, it flinches
##   (systems/green_zone/ambush.gd, bark_back).
## - bandPoop: At & { who }. A band member's poop pile (not counted as Zampanò's).
## - ambushLeave: At.
## - score: At & { amount, label? } (`label` "" when the TS leaves it undefined).
const PAYLOAD_KEYS: Dictionary[String, Array] = {
	"treat": ["x", "y", "score"],
	"digestWarning": ["x", "y"],
	"poop": ["x", "y", "surface"],
	"pee": ["x", "y", "marking", "radius", "score"],
	"peeEmpty": ["x", "y"],
	"tired": ["x", "y"],
	"poopCleaned": ["x", "y", "score"],
	"drink": ["x", "y"],
	"splash": ["x", "y"],
	"lifeLost": ["x", "y", "lives"],
	"gameOver": ["x", "y"],
	"levelComplete": ["x", "y"],
	"cat": ["x", "y", "coins", "score"],
	"ballSpawn": ["x", "y"],
	"fetch": ["x", "y", "penalty"],
	"bark": ["x", "y", "dir"],
	"barkHit": ["x", "y", "hits"],
	"bump": ["x", "y"],
	"pollutionSurge": ["x", "y", "radius", "tiles"],
	"attackStart": ["intensity"],
	"attackEnd": [],
	"bagnaskizFled": ["x", "y", "score"],
	"ambushVoice": ["x", "y", "text", "who", "loud"],
	"ambushNow": ["x", "y", "text", "who"],
	"ambushJump": ["x", "y"],
	"ambushScare": ["x", "y"],
	"ambushBark": ["x", "y", "who"],
	"bandFlinch": ["x", "y", "who"],
	"bandPoop": ["x", "y", "who"],
	"ambushLeave": ["x", "y"],
	"score": ["x", "y", "amount", "label"],
}
