extends Node
## Art access point: files from assets/ replace code-drawn placeholders.


## Optional custom font: assets/fonts/main.ttf
func font() -> Font:
	var path := "res://assets/fonts/main.ttf"
	return load(path) if ResourceLoader.exists(path) else null
