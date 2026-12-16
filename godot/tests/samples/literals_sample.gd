## Test-only (tests/unit/test_chapter_scripts.gd, the literals check): every kind of GDScript string literal its
## tokenizer reads (a line break in a one-line string too: Godot 4.8 takes it), each once in `values()`, as Godot reads
## them; the test checks the tokenizer gives exactly that list for this file (so no other literal outside comments:
## "A QUOTE IN A COMMENT", 'OR THIS', is none), and that samples/campaign/literals/escapes.json is in it.
extends RefCounted

# "NOR IN A PLAIN COMMENT" 'NOR THIS' """NOR THIS"""


static func values() -> Array:
	return [
		"PLAIN TEXT",
		'SINGLE QUOTES',
		"DOUBLE \"QUOTED\" AND 'SINGLE' INSIDE",
		'SINGLE \'QUOTED\' AND "DOUBLE" INSIDE',
		"A BACKSLASH \\ AND A NEWLINE \n AND A TAB \t END",
		"CONTROLS \r\a\b\f\v END",
		"ACCENTS \u00C8 \u00c9, A FACE \U01F600, A PAIR \uD83D\uDE00",
		"CONTINUED \
ON THE NEXT LINE",
		"""TRIPLE "DOUBLE" QUOTES
OVER TWO LINES, WITH A \n ESCAPE AND A \"""",
		'''TRIPLE 'SINGLE' QUOTES \''' END''',
		r"RAW \n \" \\ STAYS",
		r'RAW \' TOO',
		r"""RAW TRIPLE \n "QUOTE" """,
		&"A STRING NAME \t",
		^"NODE/PATH",
		"A HASH # IS NO COMMENT",
		"%d SACKS WENT TO THE SHIPS. WE SWORE. THEY DID NOT.",
		"",
		"50%% DONE",
		"A LINE BREAK IN A
ONE-LINE STRING",
	]
