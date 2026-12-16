## Port of src/core/audio/storyMusic.ts
class_name StoryMusic
extends RefCounted
## The story's own recorded tracks (assets/music), streamed like the others. StoryFlow hands them to
## the AudioEngine (`add_music`), so only a build with the story imports them: the Green Zone test
## edition, which has no story, ships without these files.
##
## Godot: each file's res:// path under godot/art/music/ (scripts/godot/sync_art.py copies assets/music/*.mp3 there).
## Streamed music has no leading-silence trim in the TS (only the decoded sound effects do: files.gd, FIRST_LOUD).

const STORY_MUSIC_FILES: Dictionary = {
	## Level 2, On the edge of dreams.
	"level2": "res://art/music/Level-2_SLY-Disco-Weapon.mp3",
	## Level 3, Venice.
	"level3": "res://art/music/Level-3_HM-Plenty-Good-Lovin.mp3",
	## Level 4, The sea.
	"level4": "res://art/music/Level-4_CRI-Brother-Sister-(RM-Remix).mp3",
	## Level 5, Zara.
	"level5": "res://art/music/Level-5_Casiopea-Space-Road.mp3",
	## Level 6, The long winter.
	"level6": "res://art/music/Level-6_Casiopea-Midnight-Rendezvous.mp3",
	## Level 7, Constantinople.
	"level7": "res://art/music/Level-7_Casiopea-Time-Limit.mp3",
	## Level 8, Back to the Greenzone.
	"level8": "res://art/music/Level-8_The-Forest-Of-My-Heart.mp3",
}

# The TS type StoryMusicTrack is a key of STORY_MUSIC_FILES: a String here.
