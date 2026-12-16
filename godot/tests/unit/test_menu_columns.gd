extends TestCase
## Port of tests/menuColumns.test.ts: a menu on a short screen goes in columns (Menu.rows_per_column,
## godot/src/ui/widgets/menu.gd) and OPTIONS in a short view (OptionsLayout.options_place,
## godot/src/ui/screens/options_layout.gd). Each it() as a test_* method. The same functions over grids against the TS
## are in test_screens_layout.gd (fixtures layout/*).

# --- describe('a menu on a short screen (a phone held sideways) goes in columns') ------------------------------------

func test_keeps_one_column_while_the_rows_fit_even_closed_up() -> void:
	# OPTIONS on the shortest portrait phone: 12 rows of 18 px (the full game's, since DIFFICULTY) fit in 330 px.
	check_bits(Menu.rows_per_column(12, 18, 330), 12)
	# 12 x 18 + 11 x 2 = 238: just fits.
	check_bits(Menu.rows_per_column(12, 18, 238), 12)
	check_bits(Menu.rows_per_column(12, 18, 237), 6)
	check_bits(Menu.rows_per_column(11, 18, 330), 11)
	# 11 x 18 + 10 x 2 = 218: just fits.
	check_bits(Menu.rows_per_column(11, 18, 218), 11)
	check_bits(Menu.rows_per_column(1, 18, 5), 1)


func test_takes_the_fewest_columns_that_fit_shared_out_evenly() -> void:
	# Sideways (about 200 px high, 160 for the rows): two columns of six.
	check_bits(Menu.rows_per_column(11, 18, 160), 6)
	check_bits(Menu.rows_per_column(12, 18, 120), 6)
	check_bits(Menu.rows_per_column(12, 18, 110), 4)
	# Very short: three columns.
	check_bits(Menu.rows_per_column(9, 18, 60), 3)

# --- describe('OPTIONS in a short view') ------------------------------------------------------------------------------
# The full game's OPTIONS: 12 buttons, 160 x 18, gaps of 6 closing to 2, then columns 8 apart.

const N: float = 12


static func _per(room: float) -> float:
	return Menu.rows_per_column(N, 18, room)


static func _width(room: float) -> float:
	return ceilf(N / _per(room)) * 160 + (ceilf(N / _per(room)) - 1) * 8


static func _height(room: float) -> float:
	var k: float = _per(room)
	var gap: float = 6.0 if room >= k * 18 + (k - 1) * 6 else JsMath.max(2, JsMath.min(6, floorf((room - k * 18) / (k - 1))))
	return k * 18 + (k - 1) * gap


func test_a_tall_upright_view_the_heading_then_one_column_a_third_of_the_way_down_as_before() -> void:
	var p: OptionsLayout.OptionsPlace = OptionsLayout.options_place(216, 465, _width, _height)
	check(p.heading_y != null, "the heading shows")
	check_bits(p.room, 465 - 40)
	check_bits(_width(p.room), 160)


func test_an_upright_view_258_to_277_px_tall_the_heading_makes_way_one_column_that_fits_across() -> void:
	for h: float in [258.0, 265.0, 277.0]:
		var p: OptionsLayout.OptionsPlace = OptionsLayout.options_place(164, h, _width, _height)
		check(p.heading_y == null, "%d: no heading" % int(h))
		check_bits(p.top, 8, "%d: top" % int(h))
		check(_width(p.room) <= 164, "%d: fits across" % int(h))
		check(p.top + _height(p.room) <= h - 8, "%d: fits down" % int(h))


func test_sideways_wide_enough_for_the_columns_the_heading_stays_and_the_rows_go_in_columns() -> void:
	var p: OptionsLayout.OptionsPlace = OptionsLayout.options_place(470, 212, _width, _height)
	check(p.heading_y != null, "the heading shows")
	check_bits(_width(p.room), 328)
