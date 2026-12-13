extends Label

func _ready() -> void:
	var uncompleted: int = SaveManager.count_state(0)
	var completed: int = SaveManager.count_state(1)
	var recomplete: int = SaveManager.count_state(2)
	var total: int = uncompleted + completed + recomplete
	var percentage: float = (completed + recomplete * 0.5) / total * 100.0
	
	
	self.text = self.text.replace("1", str(completed))
	self.text = self.text.replace("2", str(completed + recomplete))
	self.text = self.text.replace("%", str(roundi(percentage)) + "%")
