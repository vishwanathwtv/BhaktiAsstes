extends Node

signal image_downloaded(image: Image, tag: String, scene: String)

var thread: Thread
var running := false

var request_queue: Array = []
var queue_mutex := Mutex.new()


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


# ============================================
# PUBLIC FUNCTION - ADD DOWNLOAD JOB
# ============================================

func download_image(url: String, tag: String, scene: String):
	queue_mutex.lock()
	request_queue.append({
		"url": url,
		"tag": tag,
		"scene": scene
	})
	queue_mutex.unlock()


# ============================================
# THREAD LOOP
# ============================================

func _thread_loop():
	while running:
		var job = _get_next_job()

		if job == null:
			OS.delay_msec(50)
			continue

		_download_thread(job)


func _get_next_job():
	queue_mutex.lock()

	if request_queue.is_empty():
		queue_mutex.unlock()
		return null

	var job = request_queue.pop_front()
	queue_mutex.unlock()
	return job


# ============================================
# DOWNLOAD IMPLEMENTATION
# ============================================

func _debug_text2(text: String):
	EventManager.TestLabel2.text = text


func _download_thread(job: Dictionary):
	var url: String = job["url"]
	var tag: String = job["tag"]
	var scene: String = job["scene"]

	var parsed = _parse_url(url)
	print(parsed)

	var host = parsed["host"]
	var port = parsed["port"]
	var path = parsed["path"]
	var is_https = parsed["scheme"] == "https"

	var http := HTTPClient.new()

	#var err = http.connect_to_host("127.0.0.1", 8000)
	#var err = HTTPClient.
	var err
	if is_https:
		err = http.connect_to_host(host, port, TLSOptions.client())
	else:
		err = http.connect_to_host(host, port)

	if err != OK:
		print("HTTP connect failed")
		call_deferred("_emit_image_ready", null, tag, scene)
		return


	# WAIT UNTIL CONNECTED (CRITICAL FIX)
	while http.get_status() == HTTPClient.STATUS_CONNECTING or http.get_status() == HTTPClient.STATUS_RESOLVING:
		http.poll()
		OS.delay_msec(10)

	if http.get_status() != HTTPClient.STATUS_CONNECTED:
		print("HTTP not connected")
		call_deferred("_emit_image_ready", null, tag, scene)
		return

	print("HTTP Connected, sending request....")
	
	# SEND REQUEST
	err = http.request(HTTPClient.METHOD_GET, path, [], "")
	if err != OK:
		print("HTTP request failed")
		call_deferred("_emit_image_ready", null, tag, scene)
		return


	# WAIT RESPONSE
	while http.get_status() == HTTPClient.STATUS_REQUESTING:
		http.poll()
		OS.delay_msec(10)

	if http.get_status() != HTTPClient.STATUS_BODY and http.get_status() != HTTPClient.STATUS_CONNECTED:
		print("No HTTP body")
		call_deferred("_emit_image_ready", null, tag, scene)
		return

	if http.has_response():
		# If there is a response...
		var headers = http.get_response_headers_as_dictionary() # Get response headers.
		print("code: ", http.get_response_code()) # Show response code.

		## READ BODY
		#var body := PackedByteArray()
#
		#while http.get_status() == HTTPClient.STATUS_BODY:
			#http.poll()
#
			#var chunk = http.read_response_body_chunk()
			#if chunk.size() > 0:
				#body = body + chunk
#
			#OS.delay_msec(10)
		
		# READ BODY
		var body := PackedByteArray()

		while http.get_status() == HTTPClient.STATUS_BODY:
			http.poll()

			var chunk = http.read_response_body_chunk()
			
			if chunk.size() > 0:
				# Faster, O(1) memory operation
				body.append_array(chunk)
			else:
				# ONLY wait if we've drained the buffer and are waiting for the network
				OS.delay_msec(1)


		# CONVERT TO IMAGE
		
		var image := Image.new()
		var load_err = image.load_png_from_buffer(body)

		if load_err != OK:
			print("Image decode failed")
			call_deferred("_emit_image_ready", null, tag, scene)
			return


		# THREAD-SAFE SIGNAL
		call_deferred("_emit_image_ready", image, tag, scene)
	else:
		print("Didn't get any response at all. Sad.")
		call_deferred("_emit_image_ready", null, tag, scene)


# ============================================
# SAFE SIGNAL EMIT
# ============================================

func _emit_image_ready(image: Variant, tag: String, scene: String):
	image_downloaded.emit(image, tag, scene)


func _parse_url(url: String) -> Dictionary:
	var result = {
		"scheme": "http",
		"host": "",
		"port": 80,
		"path": "/"
	}

	# detect scheme
	if url.begins_with("https://"):
		result.scheme = "https"
		url = url.replace("https://", "")
		result.port = 443
	elif url.begins_with("http://"):
		result.scheme = "http"
		url = url.replace("http://", "")
		result.port = 80

	# split host and path
	var slash_index = url.find("/")
	if slash_index == -1:
		result.host = url
		result.path = "/"
	else:
		result.host = url.substr(0, slash_index)
		result.path = url.substr(slash_index)

	# check for port override
	if ":" in result.host:
		var parts = result.host.split(":")
		result.host = parts[0]
		result.port = int(parts[1])

	return result
