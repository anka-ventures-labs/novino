extends RefCounted
## Shows what a queue has waiting, one after the other, and tells it when each has been seen. The queue is that of journey/line.gd, or anything with its `presentation()`, `finish(token)` and
## signal `presentation_queued`.
##
##   var presenting := Presenting.new(line, {"card": card.present, "paper": paper.present, "scene": func(entry, done): play(entry.id, done)})
##   presenting.go_on(true)    # after a save has been read: what was waiting in it is shown again
## Keep it in a variable. It holds the queue, and nobody holds it.
##
## Each way of showing takes the entry and a Callable, which it calls when the player has gone on. A second call, or one that comes after the queue has changed, does nothing, so a reward is paid once.

## Nobody here can show this kind. The game does, and calls `finish` of its queue.
signal unknown(entry: Dictionary)

var _queue
var _ways: Dictionary
var _token := ""
var _run := 0


func _init(queue, ways: Dictionary) -> void:
	_queue = queue
	_ways = ways
	# By name: a function without one would hold this, and the queue it, for ever.
	queue.presentation_queued.connect(_queued)
	_queued({})


func _queued(_entry) -> void: go_on.call_deferred()


## Before shutting screens to replace a save. Their callbacks must not advance the old queue.
func cancel() -> void:
	_run += 1
	_token = ""


## `anew` after a save has been read, even when the same token is waiting again.
func go_on(anew := false) -> void:
	if anew: cancel()
	var entry: Dictionary = _queue.presentation()
	# What is on the screen now stays until it is done.
	if entry.is_empty():
		_token = ""
		return
	if entry.token == _token: return
	_token = entry.token
	if not _ways.has(entry.kind):
		unknown.emit(entry)
		return
	_ways[entry.kind].call(entry, _done.bind(entry.token, _run))


func _done(token: String, run: int) -> void:
	if run != _run or token != _token: return
	_token = ""
	_queue.finish(token)
	go_on()
