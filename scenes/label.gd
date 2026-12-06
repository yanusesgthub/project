extends Label

var score := 0.0

func _process(delta: float) -> void:
	score += delta * 5
	text = "Score: " + str(int(score))
