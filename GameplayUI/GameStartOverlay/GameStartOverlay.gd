extends MarginContainer

@onready var countDownLabel = get_node("CountDownLabel")
var countDown = 3
var gameStartTimer = null
var queueFreeTimer = null
# Called when the node enters the scene tree for the first time.
func _ready():
	countDownLabel.text = "[center]3[/center]"
func _process(_delta):
	if gameStartTimer:
		if ceil(gameStartTimer.get_time_left()) < countDown:
			countDown -= 1
			decrease_countDown()


func decrease_countDown():
	if countDown == 0: 
		countDownLabel.text = "[center]GO![/center]"
		gameStartTimer = Globals.create_timer("on_queueFree_timeout", "gameStartCountdownQueueFreeTimer", self)
		Globals.start_timer(gameStartTimer, 20)
	else: 
		countDownLabel.text = "[center]"+str(countDown)+"[/center]"
func game_set():
	self.set_visible(true)
	countDownLabel.text = "[center]Game Set[/center]"
func on_queueFree_timeout():
	self.set_visible(false)
