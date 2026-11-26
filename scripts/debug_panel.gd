extends CanvasLayer
## Hidden panel for testing: skip a day, add reputation and money, jump to a floor.
## Only works when "debug_panel" is true in the settings. Stub: direction D fills it in.


func enabled() -> bool:
	return bool(Config.get_value("debug_panel"))
