class_name CrewId
extends RefCounted
## Tells the host which crew member this player is, from one session to the next: a
## random id made on the first start and kept in user://crew_id.txt, apart from the look
## and the settings. The Steam account replaces it once Steam is in.
##
## The id is a secret between its owner and the host, because whoever has it can take its
## owner's place in the crew. Never log it whole (use tag()), never send it to a client,
## and never put it in spawn data or a look. Network sends it when joining, and the host
## reads it with Network.crew_id_of().
##
## --crew-id-file=PATH (after `--`) uses that file instead, so that two windows on one
## computer can be two members. An empty PATH makes an id for this run only and saves
## nothing, and so does a headless run (the tests) that isn't given a file.

const PATH := "user://crew_id.txt"
const LENGTH := 32
const _MAX_FILE_BYTES := 64

static var _mine := ""


## This player's id. The first call reads it, or makes and saves one.
static func mine() -> String:
	if _mine == "":
		var path := _path()
		_mine = read(path)
		if _mine == "":
			_mine = Crypto.new().generate_random_bytes(LENGTH / 2).hex_encode()
			_save(path)
	return _mine


## The id in a file, or "" if the file is missing or doesn't hold one.
static func read(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > _MAX_FILE_BYTES:
		return ""
	return from_bytes(file.get_buffer(file.get_length()))


## The id in bytes from a file or a peer, or "" if there's none.
static func from_bytes(bytes: PackedByteArray) -> String:
	# Decoding anything but plain ASCII logs engine errors.
	for byte in bytes:
		if byte == 0 or byte > 127:
			return ""
	var id := bytes.get_string_from_ascii().strip_edges()
	if id.length() != LENGTH:
		return ""
	for c in id:
		if not c in "0123456789abcdef":
			return ""
	return id


## A short stand-in for an id, for logs. It can't be turned back into the id.
static func tag(id: String) -> String:
	return id.sha256_text().left(8)


static func _path() -> String:
	var path := PATH if DisplayServer.get_name() != "headless" else ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--crew-id-file="):
			path = arg.trim_prefix("--crew-id-file=")
	return path


static func _save(path: String) -> void:
	if path == "":
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the crew id: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(_mine + "\n")
