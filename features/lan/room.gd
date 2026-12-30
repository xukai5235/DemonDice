extends Node

# Dedicated ENet peer, separate from SceneTree RPC and scene paths.
signal status(text: String)
signal room_changed
var nicknames := ["",""]
var ready_flags := [false,false]
var returned := [false,false]
var confirmed := [false,false]
var match_number := 1
signal preparing
signal setup_changed
signal started
const HANDS := ["石头","剪刀","布"]
var first_team := 0
var guess_round := 1
var guesses := [-1,-1]
var commitments := ["",""]
var salt_local := ""
var last_draw := ""

signal lost(text: String)
const Pool = preload("res://features/battle/match_pool.gd")
var bans := {}
const Monsters = preload("res://content/monsters/catalog.gd")
const Tactics = preload("res://features/battle/tactics.gd")
const PORT := 24862
const TIMEOUT := 10000
var peer: ENetMultiplayerPeer
var side := 0
var remote := 0
var phase := "idle"
var parties := [[],[]]
var plans := ["",""]
var inbox: Array[Array] = []
var deadline := 0
var secret := ""
var nonce := ""
var session_key := PackedByteArray()
var revision := 0
var opener := -1

func _init() -> void:
	process_mode = PROCESS_MODE_ALWAYS

func version() -> String:
	return "dice-lan11/"+str(ProjectSettings.get_setting("application/config/version"))

func configure(password: String, address := "", nickname := "") -> Error:
	close()
	side = int(not address.is_empty())
	if not valid_name(nickname):
		return ERR_INVALID_PARAMETER
	nicknames[side] = nickname
	if password.length()<8 or password.length()>32:
		return ERR_INVALID_PARAMETER
	if side and not address.is_valid_ip_address():
		return ERR_INVALID_PARAMETER
	secret = password
	peer = ENetMultiplayerPeer.new()
	peer.peer_connected.connect(_connected)
	peer.peer_disconnected.connect(_disconnected)
	var err := peer.create_server(PORT,1) if side==0 else peer.create_client(address,PORT)
	if err != OK:
		close()
		return err
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	phase = "waiting" if not side else "connecting"
	deadline = 0 if not side else Time.get_ticks_msec()+TIMEOUT
	return OK

func _valid_party(slots: Variant, plan: Variant) -> bool:
	if not slots is Array or slots.size()!=2 or not plan is String or not Tactics.PLANS.has(plan):
		return false
	var seen: Array[int] = []
	for id in slots:
		if not id is int or id<0 or id in bans.get("召唤",[]) or id>=Monsters.ALL.size() or not Monsters.fits(seen,seen.size(),id):
			return false
		seen.append(id)
	return true

func _connected(id: int) -> void:
	if phase not in ["waiting","connecting"]:
		return
	remote = id
	deadline = Time.get_ticks_msec()+TIMEOUT
	phase = "auth"
	if side==0:
		nonce = Crypto.new().generate_random_bytes(24).hex_encode()
		if not _send(["hello",version(),nonce]):
			return
	status.emit("正在核对版本和房间口令…")

func _proof(role: String, payload: Array) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256,secret.to_utf8_buffer(),var_to_bytes([version(),role,nonce,payload]))

func _tag(sender: int, raw: PackedByteArray) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256,session_key,PackedByteArray([sender])+raw)

func _send(data: Array) -> bool:
	if peer and remote:
		peer.set_target_peer(remote)
		var raw := var_to_bytes(data)
		if not session_key.is_empty():
			raw = _tag(side,raw)+raw
		if peer.put_packet(raw) != OK:
			fail("发送失败，请检查网络后重新开房。")
			return false
		return true
	return false

func _process(_delta: float) -> void:
	if not peer:
		return
	var socket := peer
	socket.poll()
	if peer != socket:
		return
	if deadline and Time.get_ticks_msec()>deadline:
		if phase == "profile":
			fail("交换昵称超时，请重新连接。")
		elif side:
			fail("连接超时，请核对房主 IP 和 UDP 24862。虚拟局域网需双方在同一网络且允许互访。")
		else:
			_reject("验证超时")
		return
	for i in mini(32,socket.get_available_packet_count()):
		if peer != socket:
			break
		var sender := socket.get_packet_peer()
		var raw := socket.get_packet()
		if sender != remote or not remote:
			continue
		if raw.size()>4096:
			_invalid("收到异常数据。")
			return
		if not session_key.is_empty():
			if raw.size()<33 or not Crypto.new().constant_time_compare(raw.slice(0,32),_tag(1-side,raw.slice(32))):
				fail("消息校验失败，请重新开房。")
				return
			raw = raw.slice(32)
		var data: Variant = bytes_to_var(raw)
		if not data is Array or data.is_empty() or not data[0] is String:
			_invalid("房间数据格式不匹配。")
			return
		_receive(data)

func _invalid(reason: String) -> void:
	if not side and phase in ["auth","confirming"]:
		_reject(reason)
	else:
		fail(reason)

func _reject(reason: String) -> void:
	if remote:
		if not _send(["reject",reason]):
			return
		if peer:
			peer.host.flush()
			peer.disconnect_peer(remote)
	remote = 0
	deadline = 0
	phase = "waiting"
	status.emit(reason+"，继续等待好友。")

func _receive(msg: Array) -> void:
	if phase in ["profile","room","draft","guess","reveal","resolved"]:
		if not _setup_packet(msg):
			fail("准备阶段信息不匹配，请重新开房。")
		return
	if phase=="playing":
		if msg[0]=="return" and msg.size()==2 and msg[1]==match_number and not returned[1-side]:
			_mark_returned(1-side)
			return
		if returned[1-side] or msg.size()!=3 or msg[0]!="turn" or not msg[1] is int or not msg[2] is Array or inbox.size()>=64:
			fail("行动消息异常，已结束连接。")
			return
		inbox.append(msg)
		return
	if side and phase=="auth" and msg.size()==3 and msg[0]=="hello" and msg[2] is String:
		if msg[1]!=version():
			fail("双方游戏版本不同，请使用相同版本。")
			return
		var salt := Crypto.new().generate_random_bytes(24).hex_encode()
		nonce = msg[2]+salt
		phase = "joining"
		_send(["join",_proof("guest",[]),salt])
	elif phase=="auth" and not side and msg.size()==3 and msg[0]=="join" and msg[2] is String:
		nonce += msg[2]
		if not msg[1] is PackedByteArray or not Crypto.new().constant_time_compare(msg[1],_proof("guest",[])):
			_reject("口令错误")
			return
		phase = "confirming"
		deadline = Time.get_ticks_msec()+TIMEOUT
		_send(["welcome",_proof("host",[])])
	elif phase=="joining" and side and msg[0]=="welcome" and msg.size()==2:
		if not msg[1] is PackedByteArray or not Crypto.new().constant_time_compare(msg[1],_proof("host",[])):
			fail("房间身份验证失败。")
			return
		if _send(["ready",_proof("ready",[])]):
			_prepare()
	elif phase=="confirming" and not side and msg.size()==2 and msg[0]=="ready":
		if not msg[1] is PackedByteArray or not Crypto.new().constant_time_compare(msg[1],_proof("ready",[])):
			_reject("开局确认失败")
			return
		_prepare()
	elif side and msg[0]=="reject" and msg.size()==2 and msg[1] is String:
		fail(msg[1].left(40)+"，请重新加入。")
	else:
		_invalid("房间握手顺序错误。")

func _prepare() -> void:
	deadline = Time.get_ticks_msec()+TIMEOUT
	session_key = _proof("session",[])
	phase = "profile"
	secret = ""
	peer.refuse_new_connections = true
	_send(["profile",nicknames[side]])

static func valid_name(value: Variant) -> bool:
	if not value is String or value.length() not in range(1,9) or value != value.strip_edges():
		return false
	for c in value:
		var n: int = c.unicode_at(0)
		if n < 32 or (n >= 127 and n <= 159) or (n >= 0x200b and n <= 0x200f) or (n >= 0x2028 and n <= 0x202e) or (n >= 0x2060 and n <= 0x206f) or n == 0xfeff:
			return false
	return true

func ready_up() -> void:
	if phase == "room" and not ready_flags[side] and _send(["prepared",match_number]):
		_mark_ready(side)

func _mark_ready(player: int) -> void:
	ready_flags[player] = true
	room_changed.emit()
	if false not in ready_flags:
		bans = Pool.draw((nonce+"/"+str(match_number)).sha256_buffer().decode_u32(0))
		phase = "draft"
		preparing.emit()

func return_to_room() -> void:
	if phase == "playing" and not returned[side] and _send(["return",match_number]):
		_mark_returned(side)

func _mark_returned(player: int) -> void:
	returned[player] = true
	if false not in returned:
		match_number += 1
		_reset_match()
		phase = "room"
	room_changed.emit()

func confirm_result() -> void:
	if phase == "reveal" and not confirmed[side] and _send(["ack",guess_round]):
		_acknowledge(side)

func _acknowledge(player: int) -> void:
	confirmed[player] = true
	if false in confirmed:
		setup_changed.emit()
		return
	if guesses[0] == guesses[1]:
		last_draw = HANDS[guesses[0]]
		guess_round += 1
		guesses = [-1,-1]
		commitments = ["",""]
		confirmed = [false,false]
		salt_local = ""
		phase = "guess"
		setup_changed.emit()
	else:
		phase = "resolved"
		setup_changed.emit()
		if not side:
			opener = randi_range(0,1)
			if _send(["start",first_team,opener]):
				_begin()

func lock_party(slots: Array[int], plan: String) -> void:
	if phase!="draft" or plans[side]!="" or not _valid_party(slots,plan):
		return
	if _send(["lock",slots,plan]):
		_locked(side,slots,plan)

func _locked(player: int, slots: Array, plan: String) -> void:
	parties[player] = slots.duplicate()
	plans[player] = plan
	if "" not in plans:
		phase = "guess"
	setup_changed.emit()

func _commitment(player: int, hand: int, salt: String) -> String:
	return ("%s/%d/%d/%d/%d/%s" % [nonce,match_number,guess_round,player,hand,salt]).sha256_text()

func choose_hand(hand: int) -> void:
	if phase!="guess" or guesses[side]!=-1 or hand not in range(3):
		return
	salt_local = Crypto.new().generate_random_bytes(24).hex_encode()
	guesses[side] = hand
	commitments[side] = _commitment(side,hand,salt_local)
	if _send(["commit",guess_round,commitments[side]]):
		_reveal_if_ready()

func _reveal_if_ready() -> void:
	if "" not in commitments:
		if not _send(["reveal",guess_round,guesses[side],salt_local]):
			return
	setup_changed.emit()

func _setup_packet(msg: Array) -> bool:
	var other := 1-side
	match msg[0]:
		"profile":
			if phase!="profile" or msg.size()!=2 or not valid_name(msg[1]):
				return false
			deadline = 0
			nicknames[other] = msg[1]
			phase = "room"
			room_changed.emit()
		"prepared":
			if phase!="room" or msg.size()!=2 or msg[1]!=match_number or ready_flags[other]:
				return false
			_mark_ready(other)
		"lock":
			if phase!="draft" or plans[other]!="" or msg.size()!=3 or not _valid_party(msg[1],msg[2]):
				return false
			_locked(other,msg[1],msg[2])
		"commit":
			if phase!="guess" or commitments[other]!="" or msg.size()!=3 or msg[1]!=guess_round or not msg[2] is String or msg[2].length()!=64:
				return false
			commitments[other] = msg[2]
			_reveal_if_ready()
		"reveal":
			if phase!="guess" or "" in commitments or msg.size()!=4 or msg[1]!=guess_round or not msg[2] is int or msg[2] not in range(3) or not msg[3] is String:
				return false
			if _commitment(other,msg[2],msg[3])!=commitments[other]:
				return false
			guesses[other] = msg[2]
			first_team = -1 if guesses[0]==guesses[1] else (0 if posmod(guesses[1]-guesses[0],3)==1 else 1)
			phase = "reveal"
			setup_changed.emit()
		"ack":
			if phase!="reveal" or confirmed[other] or msg.size()!=2 or msg[1]!=guess_round:
				return false
			_acknowledge(other)
		"start":
			if not side or phase!="resolved" or msg.size()!=3 or msg[1]!=first_team or not msg[2] is int or msg[2] not in range(2):
				return false
			opener = msg[2]
			_begin()
		_:
			return false
	return true

func _begin() -> void:
	phase = "playing"
	started.emit()

func submit(action: Array) -> void:
	if phase=="playing" and _send(["turn",revision,action]) and not side:
		revision += 1

func _disconnected(id: int) -> void:
	if id != remote:
		return
	remote = 0
	if not side and phase in ["auth","confirming"]:
		deadline = 0
		phase = "waiting"
		status.emit("好友已离开，继续等待连接。")
	else:
		# Finish polling first. A cancelled connection must not close its replacement.
		_finish_disconnect.call_deferred(peer)

func _finish_disconnect(socket: ENetMultiplayerPeer) -> void:
	if peer == socket and not remote:
		fail("好友已断开连接，当前对局已结束。" if not session_key.is_empty() else "无法连接房间，请核对 IP、口令和版本。")

func fail(reason: String) -> void:
	if not peer:
		return
	close()
	lost.emit(reason)

func close() -> void:
	if remote and peer and peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
		var id := remote
		remote = 0
		peer.disconnect_peer(id)
		peer.host.flush()
	remote = 0
	if peer:
		peer.close()
		peer = null
	phase = "idle"
	session_key.clear()
	nonce = ""
	nicknames = ["",""]
	match_number = 1
	secret = ""
	deadline = 0
	_reset_match()

func _reset_match() -> void:
	bans = {}
	ready_flags = [false,false]
	returned = [false,false]
	confirmed = [false,false]
	opener = -1
	first_team = 0
	guess_round = 1
	guesses = [-1,-1]
	commitments = ["",""]
	last_draw = ""
	salt_local = ""
	parties = [[],[]]
	plans = ["",""]
	inbox.clear()
	revision = 0

func _exit_tree() -> void:
	close()
