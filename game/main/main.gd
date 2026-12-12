extends Control

const Dungeon = preload("res://game/main/dungeon.gd")
const SKILLS = ["space","e","q"]
const MOVES = ["move_up","move_right","move_down","move_left"]
const INTRO = [
	"왕이 500원을 건넸다.  “수고했네! 내일 또 마왕 젠 되니 일찍 나오게.”",
	"차기 마왕 급구!   주 4일제   ·   마왕성 제공   ·   사망 시 즉시 면접",
	"용사  “때려치웁니다! 저 죽어서 마왕 할 거예요!”",
	"대성녀  “후임 구할 때까지는 절대 못 죽으세요. 얘들아, 풀힐 넣어라!!”"
]
var game = Dungeon.new()
var choices = []
var mode = ""
var stock = []
var routes = []
var locked = false

func _ready():
	$Board.game = game
	for i in 3:
		get_node("Skill"+str(i)).pressed.connect(play.bind(SKILLS[i]))
	for i in 4:
		$Overlay.get_node("Choice"+str(i)).pressed.connect(choose.bind(i))
	menu("intro","용사 때려치우고 마왕합니다","마왕 토벌 100회째   ·   오늘도 야근이다.\nSpace 또는 아무 컷을 클릭해 지원하기",INTRO)
	for i in 4:
		$Overlay.get_node("Choice"+str(i)).tooltip_text = "면접 시작"
	$Board.hide()

func menu(state,title,story,options):
	mode = state
	choices = options
	$Overlay.show()
	$Overlay/Header.text = title
	$Overlay/Story.text = story
	for i in 4:
		var b = $Overlay.get_node("Choice"+str(i))
		b.disabled = false
		b.visible = i<options.size()
		b.tooltip_text = ""
		if b.visible:
			b.text = "%d    %s" % [i+1,options[i]]

func enter(level,hard=false):
	game.start(level,hard)
	mode = "play"
	$Overlay.hide()
	$Board.show()
	$Board.burst = 0
	refresh()

func _unhandled_input(event):
	if locked:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if mode!="play":
			if event.is_action_pressed("restart") and mode=="end":
				choose(0)
			elif event.keycode in [KEY_ENTER,KEY_SPACE] and mode in ["intro","end"]:
				choose(0)
			elif event.keycode>=KEY_1 and event.keycode<=KEY_4:
				choose(event.keycode-KEY_1)
			return
		for i in 4:
			if event.is_action_pressed(MOVES[i]):
				play(game.DIRS[i])
				return
		for key in SKILLS:
			if event.is_action_pressed(key):
				play(key)
				return
	if mode=="play" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var cell = Vector2i(($Board.to_local(event.position)/$Board.SIZE).floor())
		play(cell-game.hero)

func play(action):
	if locked or mode!="play" or not game.act(action):
		return
	refresh()
	$Board.skill = str(action)
	if game.hurt or game.healed or str(action) in ["q","e"]:
		$Board.burst = 0.38
	if game.hurt or game.healed:
		$Effect.stream = $Sound.alarm if game.healed else $Sound.coin
		if $Effect.stream:
			$Effect.play()
		locked = true
		var tween = create_tween()
		tween.tween_property($Board,"position",Vector2(301,42),0.035)
		tween.tween_property($Board,"position",Vector2(297,45),0.05)
		await tween.finished
		locked = false
	if game.result:
		finish()

func finish():
	if game.result!="clear":
		var why = "면접 시간이 마감됐습니다." if game.result=="timeout" else "과잉 치유! 완벽한 건강 상태입니다."
		menu("end","이직 실패… 계약 100년 연장",why+"\n반짝이는 보호막 속에서 왕과 대성녀가 계약서에 도장을 찍었다.",["R   처음부터 다시 지원"])
	elif game.stage==4:
		menu("end","이직 성공! 지옥행 급행열차 탑승","선글라스를 쓴 영혼이 지옥문으로 걸어 들어갔다.\n대성녀  “용사님!! 인수인계는 하고 가셔야죠!!”",["R   다시 지원"])
	else:
		game.gold += 50
		stock = draw_cards("elite" if game.elite else "reward")
		var prompt = "퇴직금 +50 G    ·    저주 유물을 하나 선택하세요."
		if game.elite:
			prompt += "\n전설을 모두 보유했다면 일반 보상으로 대체됩니다."
		menu("reward","%d차 %s 통과!"%[game.stage+1,game.NAMES[game.stage]],prompt,card_labels(false))

func draw_cards(kind):
	var pool = []
	var legends = []
	for i in game.CARDS.size():
		if i in game.cards:
			continue
		if game.CARDS[i][2]=="전설":
			legends.append(i)
		else:
			pool.append(i)
	pool.shuffle()
	legends.shuffle()
	if kind=="shop":
		pool.append_array(legends)
		pool.shuffle()
	elif kind=="elite":
		if legends:
			pool = legends
	elif pool.size()<3:
		pool.append_array(legends)
	return pool.slice(0,3 if kind!="shop" else 2)

func price(id):
	return {"일반":40,"희귀":60,"전설":90}[game.CARDS[id][2]]

func card_labels(shop):
	var labels = []
	for id in stock:
		var card = game.CARDS[id]
		var cost = "    %d G"%price(id) if shop else ""
		labels.append("[%s]  %s    ·    %s%s\n%s"%[card[2],card[0],card[1],cost,card[3]])
	return labels

func shop_menu():
	var labels = card_labels(true)
	if game.blessing:
		labels.append("축복 제거   ·   방어력 +%d 해제    20 G"%game.blessing)
	labels.append("다음 면접으로")
	menu("shop","지옥 암시장     %d G"%game.gold,"브로커  “여신의 부활 축복도 지워드립니다.”",labels)
	for i in labels.size()-1:
		$Overlay.get_node("Choice"+str(i)).disabled = game.gold < (price(stock[i]) if i<stock.size() else 20)

func choose(index):
	if index<0 or index>=choices.size() or mode=="play":
		return
	if $Overlay.get_node("Choice"+str(index)).disabled:
		return
	match mode:
		"intro","end":
			game = Dungeon.new()
			$Board.game = game
			enter(0)
		"reward":
			game.cards.append(stock[index])
			game.blessing += 5
			routes = ["일반 면접실","지옥 암시장"]
			if game.stage<3:
				routes.append("치유의 성소")
				routes.shuffle()
				routes.resize(2)
			var labels = []
			for route in routes:
				labels.append(route+"    ·    "+{"일반 면접실":"표준 전투","지옥 암시장":"쇼핑 후 표준 전투","치유의 성소":"사제 +2명, −3턴, 전설 우선 보상"}[route])
			menu("route","다음 층   ·   "+game.NAMES[game.stage+1],"강제 부활   ·   축복으로 방어력 +5    /    퇴직금 %d G"%game.gold,labels)
		"route":
			if routes[index]=="지옥 암시장":
				stock = draw_cards("shop")
				shop_menu()
			else:
				enter(game.stage+1,routes[index]=="치유의 성소")
		"shop":
			if index==choices.size()-1:
				enter(game.stage+1)
			elif index<stock.size():
				var id = stock.pop_at(index)
				game.gold -= price(id)
				game.cards.append(id)
				shop_menu()
			else:
				game.gold -= 20
				game.blessing = 0
				shop_menu()

func refresh():
	$Board.queue_redraw()
	$Floor.text = "%dF   %s%s\n남은 턴   %02d / %02d"%[game.stage+1,game.NAMES[game.stage]," · 성소" if game.elite else "",game.limit-game.turn+1,game.limit]
	$Health.max_value = game.maximum
	$Health.value = game.hp
	var gate = clampi(int(4.0*(1.0-float(game.hp)/game.maximum)),0,4)
	var status = {}
	for effect in game.effects:
		status[effect[0]] = maxi(status.get(effect[0],0),effect[2])
	var lines = []
	for key in status:
		lines.append("%s %d턴"%[key,status[key]])
	$Info.text = "현세 잔류   %d / %d\n보호막   %d / 50    방어 %d\n퇴직금   %d G\n지옥문  %s   %s\n%s"%[game.hp,game.maximum,game.shield,game.blessing-(10 if 0 in game.cards else 0),game.gold,"◆".repeat(gate)+"◇".repeat(4-gate),["ㅠ_ㅠ","-_-","^_^",">▽<","★▽★"][gate],"   ".join(lines)]
	$Cards.text = "저주 유물   %d\n"%game.cards.size()
	var tips = []
	for id in game.cards:
		$Cards.text += "· "+game.CARDS[id][0]+"\n"
		tips.append(game.CARDS[id][1])
	$Cards.tooltip_text = "\n".join(tips)
	$Skill0.text = "Space  사직서   피해 ×%s  힐 ×2"%("4" if 3 in game.cards else "2.5")
	$Skill1.text = "E   도발   "+("%d턴 대기"%game.cooldown if game.cooldown else "반경 2칸")
	$Skill1.disabled = game.cooldown>0
	$Skill2.text = "Q   비상 독약   "+("사용 완료" if game.used else "−15 · 독 3턴")
	$Skill2.disabled = game.used
	$Log.text = "\n".join(game.log_lines.slice(-6))
	$Hint.text = ["기둥 뒤에서 사제의 시야를 피하세요.","고블린 가까이에서 도발하고 다음 턴에 사직서를 흔드세요.","보호막은 HP보다 먼저 깎입니다.","매 턴 외곽 한 칸이 용암으로 변합니다.","성물 0에 폭발합니다. 붉은 범위에서 사직서를 흔드세요."][game.stage]
	if game.healed:
		$Hint.text = "으악! 건강해졌어!"
	elif game.hurt:
		$Hint.text = "퇴사각 +1!"
	if game.stun:
		$Hint.text += "   ·   대성녀 기절 1턴"

func _exit_tree():
	$Sound.stop()
	$Effect.stop()
