## The story's opening, told while you play (`IntroLines`).
extends TestCase


func test_a_line_rises_holds_and_fades() -> void:
	check_eq(IntroLines.alpha(0.0, 3.0, 1.0), 0.0, "nothing the moment it appears")
	check_eq(IntroLines.alpha(1.0, 3.0, 1.0), 1.0, "held")
	check(IntroLines.alpha(3.5, 3.0, 1.0) < 1.0, "fading")
	check_eq(IntroLines.alpha(4.0, 3.0, 1.0), 0.0, "gone")


func test_act_one_tells_it_over_the_first_course() -> void:
	var act: ActConfig = load("res://config/act1.tres")
	check_eq(act.intro_lines.size(), act.intro_at_x.size(), "a spot for every line")
	for i in range(1, act.intro_at_x.size()):
		check(act.intro_at_x[i] > act.intro_at_x[i - 1], "the spots run left to right")
	var words := 0
	for line in act.intro_lines:
		check(line == line.to_upper(), "a card's words are capitals (TONE.md)")
		words += line.split(" ").size()
	check(words <= 24, "a short read (%d words)" % words)
