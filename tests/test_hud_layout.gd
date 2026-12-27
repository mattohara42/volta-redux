## `GAMEPLAY.md` rule 9: the sword counter lives on the hero. It sits centred
## over his head, in whole pixels, and never leaves the screen.
extends TestCase

const SCREEN := Vector2(640.0, 360.0)


func test_three_swords_and_one_flame_make_one_narrow_row() -> void:
	# 5 + 7 + 7 for the swords, 4 of gap, 5 for the flame.
	check_eq(HudLayout.row_width(3, 1), 28.0, "about as wide as the hero")
	check_eq(HudLayout.row_width(0, 0), 0.0, "nothing to show, no width")
	check_eq(HudLayout.row_width(2, 0), 12.0, "no flames, no gap")
	check_eq(HudLayout.row_width(0, 2), 12.0, "no swords, no gap")


func test_the_row_sits_centred_just_above_his_head() -> void:
	var head := Vector2(320.0, 200.0)
	var origin := HudLayout.row_origin(head, 3, 1, 0, SCREEN)
	check_eq(origin.x + HudLayout.row_width(3, 1) * 0.5, 320.0, "centred on him")
	check_eq(origin.y + HudLayout.SWORD_SIZE.y + HudLayout.HEAD_GAP, 200.0, "its foot a few pixels over his head")


func test_the_row_lands_on_whole_pixels() -> void:
	var origin := HudLayout.row_origin(Vector2(320.4, 200.6), 2, 1, 0, SCREEN)
	check_eq(origin, origin.round(), "no sub-pixel smear")


func test_the_row_stays_on_screen() -> void:
	var top_left := HudLayout.row_origin(Vector2(1.0, 4.0), 3, 1, 0, SCREEN)
	check_eq(top_left, Vector2(HudLayout.EDGE, HudLayout.EDGE), "pushed back in at the top left")
	var right := HudLayout.row_origin(Vector2(639.0, 200.0), 3, 1, 0, SCREEN)
	check_eq(right.x + HudLayout.row_width(3, 1), SCREEN.x - HudLayout.EDGE, "and at the right")
	var with_gems := HudLayout.row_origin(Vector2(320.0, 4.0), 3, 1, 2, SCREEN)
	check(with_gems.y - HudLayout.gem_band(2) >= HudLayout.EDGE, "the gems above it too")


func test_flames_follow_the_swords_with_their_feet_level() -> void:
	var flame := HudLayout.flame_at(0, 3)
	check_eq(flame.x, 5.0 + 14.0 + HudLayout.GROUP_GAP, "after the last sword and the gap")
	check_eq(flame.y + HudLayout.FLAME_SIZE.y, HudLayout.SWORD_SIZE.y, "standing on the same line")
	check_eq(HudLayout.flame_at(1, 0).x, HudLayout.FLAME_SPACING, "with no swords they start at the left")


func test_gems_sit_centred_above_the_row() -> void:
	var width := HudLayout.row_width(3, 1)
	var first := HudLayout.gem_centre(0, 1, width)
	check(absf(first.x - width * 0.5) <= 1.0, "one gem, over the middle")
	check(first.y + HudLayout.GEM_SIZE.y * 0.5 <= 0.0, "above the row, not over it")


## The counter shows on a change, stays a moment, then fades away (Matt,
## 2026-12-27: always on was too distracting).
func test_the_counter_shows_on_a_change_then_fades() -> void:
	check_eq(HudLayout.shown(0.0, 1.0, 0.5), 1.0, "whole the moment the tally changes")
	check_eq(HudLayout.shown(1.0, 1.0, 0.5), 1.0, "still whole at the end of its moment")
	check(is_equal_approx(HudLayout.shown(1.25, 1.0, 0.5), 0.5), "half gone halfway through the fade")
	check_eq(HudLayout.shown(1.5, 1.0, 0.5), 0.0, "gone once the fade is over")
	check_eq(HudLayout.shown(60.0, 1.0, 0.5), 0.0, "and stays gone until the next change")
	check_eq(HudLayout.shown(2.0, 1.0, 0.0), 0.0, "no fade: it simply goes")
