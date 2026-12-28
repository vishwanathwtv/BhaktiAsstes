extends Node

#@export var websocket_url := "wss://cricstats-service.nd76zgz5cxqb4.ap-south-1.cs.amazonlightsail.com/ws/web_gfx/godot"
#@export var websocket_url := "ws://127.0.0.1:8999/ws/web_gfx/godot"
#@export var websocket_url := "ws://127.0.0.1:8000/ws/web_gfx/godot"
#@export var websocket_url := "ws://13.126.198.182/ws/web_gfx/godot"
#@export var websocket_url := "wss://cricstats-data.nd76zgz5cxqb4.ap-south-1.cs.amazonlightsail.com/ws/web_gfx/godot"
@export var websocket_url := "ws://127.0.0.1:9876"


signal json_received(data : Dictionary)
signal OnBinary(data : PackedByteArray)

var socket := WebSocketPeer.new()

var thread : Thread
var running := false
var reconnect_delay := 3.0


func _ready():
	start_worker()


func start_worker():
	if thread and thread.is_alive():
		return

	running = true
	thread = Thread.new()
	thread.start(_thread_loop)


func stop_worker():
	running = false
	if thread:
		thread.wait_to_finish()


func _exit_tree():
	stop_worker()


# ==============================
# THREAD LOOP
# ==============================

func _set_debug_text(text : String):
	return
	EventManager.TestLabel.text = text


func _thread_loop():

	while running:

		socket.poll()
		var state = socket.get_ready_state()

		match state:

			WebSocketPeer.STATE_OPEN:
				call_deferred("_set_debug_text", "socket connected")
				_handle_packets_thread()

			WebSocketPeer.STATE_CONNECTING:
				# Just wait, poll continues
				pass

			WebSocketPeer.STATE_CLOSING:
				call_deferred("_set_debug_text", "socket closing")

			WebSocketPeer.STATE_CLOSED:
				call_deferred("_set_debug_text", "socket closed, retrying...")
				print("Thread: attempting reconnect in ", reconnect_delay, " seconds")

				OS.delay_msec(int(reconnect_delay * 1000))

				var err = socket.connect_to_url(websocket_url)
				if err != OK:
					print("Reconnect failed immediately")
				else:
					print("Reconnecting...")

		# avoid 100% CPU
		OS.delay_msec(16)


# ==============================
# PACKET HANDLING IN THREAD
# ==============================

func _handle_packets_thread():

	while socket.get_available_packet_count() > 0:

		var packet = socket.get_packet()

		if socket.was_string_packet():
			var text = packet.get_string_from_utf8()

			# CANNOT emit from thread → defer to main thread
			call_deferred("_emit_text_safe", text)
			call_deferred("_set_debug_text", text)

		else:
			call_deferred("_emit_binary_safe", packet)


# ==============================
# SAFE SIGNAL EMIT (MAIN THREAD)
# ==============================

func _emit_text_safe(text : String):
	
	json_received.emit(JSON.parse_string(text))


func _emit_binary_safe(data : PackedByteArray):
	OnBinary.emit(data)


# ==============================
# SEND FUNCTION (THREAD SAFE)
# ==============================

func send_json(json_string : String):

	# sending must also be done from thread
	call_deferred("_send_text_safe", json_string)


func _send_text_safe(json_string):

	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(json_string)
	else:
		print("Socket not connected, message dropped.")
