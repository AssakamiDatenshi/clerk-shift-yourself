extends RefCounted
## The "How to play" window of the main menu and the pause menus: slides, one mechanic on each
## (scripts/help_slides.gd).

const HelpSlides := preload("res://scripts/help_slides.gd")


## owner: the node that shows the window; if it has a "modal" variable (office, street) the
## window is stored there so that the game waits. back (may be empty) is called on Esc.
static func open(owner: Node, back: Callable = Callable()) -> Control:
	return HelpSlides.open(owner, back)
