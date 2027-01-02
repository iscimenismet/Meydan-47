extends RefCounted
## KA3/Oyun/savunma.mjs dosyasının birebir karşılığı: maç durumu ve olayları.

const AYAR := {
	"setup": 90.0, "pause": 35.0, "waves": [{"count": 6, "interval": 5.0}, {"count": 9, "interval": 4.0}, {"count": 12, "interval": 3.0}],
	"team": 7, "reinforcement": 3, "delay": 20.0, "kits": 2, "install": 6.0, "repairs": 2, "repairHP": 25, "maxActive": 6,
	"pads": [[-25, -29], [25, -29], [-25, 29], [25, 29]], "relay": [11, -6], "vehicles": [[21, -1], [12, 12]]
}

var emit: Callable
var c := AYAR
var s := {}

func _init(olay := Callable(), kayit := "") -> void:
	emit = olay
	if kayit != "":
		s = JSON.parse_string(kayit)
		for a in ["wave", "hp", "repairs", "sent"]:
			s[a] = int(s[a])
	else:
		var takim: Array = []
		for i in c.team:
			takim.append("A%d" % (i + 1))
		s = {"stage": "prepare", "left": c.setup, "wave": 0, "hp": 100, "repairs": c.repairs, "squad": takim,
			"pads": c.pads.map(func(_p): return null), "eta": null, "called": false, "live": [], "sent": 0, "next": 0.0, "elapsed": 0.0}

func _yay(olay: String, veri = null) -> void:
	if emit.is_valid():
		emit.call(olay, veri)

func ended() -> bool:
	return s.stage in ["won", "lost"]

func save() -> String:
	return JSON.stringify(s)

func _kurulu() -> int:
	return s.pads.filter(func(p): return p != null).size()

func install(i: int) -> bool:
	if s.stage not in ["prepare", "break"] or i < 0 or i >= s.pads.size() or s.pads[i] != null or _kurulu() >= c.kits:
		return false
	s.pads[i] = {"timer": c.install, "operator": null}
	_yay("build", i)
	return true

func assign(id: String, i) -> bool:
	var p = null if i == null else s.pads[i]
	if ended() or id not in s.squad or (i != null and (p == null or p.timer > 0 or (p.operator != null and p.operator != id))):
		return false
	for x in s.pads:
		if x != null and x.operator == id:
			x.operator = null
	if p != null:
		p.operator = id
	_yay("order", {"id": id, "pad": i})
	return true

func call_team() -> bool:
	if ended() or s.called:
		return false
	s.called = true
	s.eta = c.delay
	_yay("radio")
	return true

func repair() -> bool:
	if s.stage != "break" or s.hp >= 100 or s.repairs == 0:
		return false
	s.repairs -= 1
	s.hp = mini(100, s.hp + c.repairHP)
	_yay("repair", s.hp)
	return true

func resolve(id: String, damage := 0) -> bool:
	if ended() or id not in s.live or damage < 0:
		return false
	s.live.erase(id)
	s.hp = maxi(0, s.hp - damage)
	if s.hp == 0:
		s.stage = "lost"
		_yay("lost")
	return true

func tick(dt: float) -> void:
	if not is_finite(dt) or dt <= 0.0 or ended():
		return
	s.elapsed += dt
	for i in s.pads.size():
		var p = s.pads[i]
		if p != null and p.timer > 0:
			p.timer = maxf(0.0, p.timer - dt)
			if p.timer == 0.0:
				_yay("ready", i)
	if s.eta != null:
		s.eta -= dt
		if s.eta <= 0:
			s.eta = null
			var ids: Array = []
			for i in c.reinforcement:
				ids.append("T%d" % (i + 1))
			s.squad.append_array(ids)
			_yay("arrive", ids)
	if s.stage != "wave":
		var old: float = s.left
		s.left = maxf(0.0, old - dt)
		if old > 10 and s.left <= 10:
			_yay("alarm")
		if s.left > 0:
			return
		s.stage = "wave"
		s.wave += 1
		s.sent = 0
		s.next = 0.0
		_yay("wave", s.wave)
	var w: Dictionary = c.waves[s.wave - 1]
	s.next -= dt
	if s.sent < w.count and s.next <= 0 and s.live.size() < c.maxActive:
		s.sent += 1
		var id := "W%d_%d" % [s.wave, s.sent]
		s.live.append(id)
		s.next = w.interval
		_yay("spawn", id)
	if s.sent == w.count and s.live.is_empty() and not ended():
		s.stage = "won" if s.wave == c.waves.size() else "break"
		s.left = 0.0 if s.stage == "won" else c.pause
		_yay(s.stage)
