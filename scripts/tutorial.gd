class_name Tutorial
extends Node2D
## 그림 설명. 게임 시작 · 첫 전투 · 첫 메뉴 · 첫 상점에서 묶음으로 한 번만 뜨고, 메뉴 > 도움말에서 언제든 볼 수 있다.

const GROUPS := {
	"start": ["게임 시작", ["start", "goal", "talk", "lamp", "field"]],
	"battle": ["첫 전투", ["battle", "target", "weak", "boost", "guard"]],
	"menu": ["첫 메뉴", ["menu", "m1", "m3", "save"]],
	"shop": ["첫 상점", ["shop"]]}

## 그림 요소: ch 인물 / en 적 / key 키 / txt 글자 / icon / spr 타일 / shield / elem / bp / arr 화살표 / mark 목표 / box 조준 / bar / panel
## id: [제목, [[그림, [설명...]], ...]]
const TOUCH := [[[["key", "◀▲▼▶", 24, 16, "움직이기"], ["key", "Z", 24, 38, "말 걸기 · 조사 · 결정"], ["key", "X", 190, 16, "메뉴 열기 · 취소"], ["key", "E", 190, 38, "누르고 있으면 빨리"]],
	["화면의 버튼으로 합니다. 방향 버튼은 누른 채 밀어도 됩니다.", "E를 누르고 있으면 대사와 전투가 빨리 지나갑니다.", "문이나 길 끝으로 걸어가면 다른 곳으로 이동합니다."]]]      # 휴대폰 웹판의 "start"
const DATA := {
	"start": ["기본 조작", [[[["key", "◀▲▼▶", 24, 16, "움직이기"], ["key", "Z", 24, 38, "말 걸기 · 조사 · 결정"], ["key", "X", 190, 16, "메뉴 열기 · 취소"], ["key", "Shift", 190, 38, "걷기/달리기"], ["key", "F11", 190, 58, "전체 화면"]],
		["대화는 Z로 넘깁니다. E를 누르고 있으면 빨리 넘어갑니다.", "게임패드는 A가 결정, B가 취소, Y가 메뉴입니다.", "문이나 길 끝으로 걸어가면 다른 곳으로 이동합니다."]]]],
	"move": ["움직이기", [[[["ch", "Boy", 60, 24, 3], ["arr", 104, 44, 150], ["key", "▲", 226, 10, ""], ["key", "◀", 208, 28, ""], ["key", "▼", 226, 28, ""], ["key", "▶", 244, 28, ""]],
		["방향키나 WASD로 움직입니다.", "문이나 길 끝으로 걸어가면 다른 곳으로 이동합니다.", "부딪히는 물건 앞에서 Z를 누르면 살펴볼 수 있습니다."]]]],
	"goal": ["목표 표시", [[[["mark", "!", "main", 50, 36], ["txt", "다음 이야기", 24, 48, "gold"], ["mark", "?", "sub", 160, 36], ["txt", "받은 의뢰", 138, 48, "blue"], ["mark", "…", "give", 270, 36], ["txt", "새 의뢰", 252, 48, "green"]],
		["어디로 갈지 모르겠다면 노란 !를 따라가세요.", "화면 밖에 있으면 가장자리의 화살표가 방향을 알려 줍니다.", "왼쪽 위에는 지금 할 일이 글로 나옵니다."]]]],
	"talk": ["말 걸기", [[[["ch", "Boy", 100, 20, 3, 3], ["ch", "Princess", 170, 20, 3, 2], ["key", "Z", 246, 34, "말 걸기"]],
		["사람 앞에서 바라보고 Z를 누르면 이야기합니다.", "말을 걸 수 있으면 머리 위에 작은 화살표가 나타납니다.", "보물상자와 표지판도 같은 방법으로 살펴봅니다."]]]],
	"chest": ["보물상자", [[[["ch", "Boy", 100, 20, 3, 3], ["spr", "Items/Treasure/LittleTreasureChest", 0, 0, 16, 16, 164, 22, 3], ["key", "Z", 246, 34, "열기"]],
		["상자 앞에서 Z를 누르면 열립니다.", "좋은 무기나 갑옷이 나오면 메뉴의 '장비'에서 바꿔 주세요."]]]],
	"lamp": ["등불", [[[["lamp", 60, 6], ["txt", "쉬기    모두 회복하고 저장", 120, 12, "ink"], ["txt", "저장    원하는 칸에 기록", 120, 30, "ink"], ["txt", "이동    밝힌 등불로 바로 가기", 120, 48, "ink"]],
		["등불 앞에서 Z를 누르면 쉬거나 저장할 수 있습니다.", "쉬면 쓰러뜨린 적들도 다시 나타납니다.", "강한 적과 싸우기 전에는 꼭 들르세요."]]]],
	"field": ["돌아다니는 적", [[[["en", "slime", 70, 20, 3], ["ch", "Boy", 226, 20, 3, 2], ["arr", 210, 44, 130], ["txt", "뒤에서 다가가면 기습!", 118, 6, "gold"]],
		["적과 닿으면 전투가 시작됩니다.", "들키기 전에 먼저 부딪히면 '기습'이 되어 유리합니다.", "느낌표를 띄우고 쫓아오면 들킨 것입니다. 도망쳐도 됩니다."]]]],
	"menu": ["메뉴", [[[["key", "▲▼", 30, 12, "항목 고르기"], ["key", "Z", 30, 34, "들어가기"], ["key", "X", 180, 12, "뒤로 · 닫기"], ["key", "◀▶", 180, 34, "동료 바꾸기"]],
		["체력 회복, 장비 교체, 저장을 여기서 합니다.", "길이 막히면 '나가기'에서 지역 입구로 돌아갈 수 있습니다.", "더 자세한 설명은 '도움말'에 모두 모여 있습니다."]]]],
	"m0": ["상태 보기", [[[["ch", "Boy", 40, 14, 3], ["txt", "체력  다 닳으면 쓰러진다", 110, 18, "green"], ["txt", "기력  기술을 쓸 때 든다", 110, 38, "blue"]],
		["공격·마력은 주는 피해, 방어·저항은 받는 피해와 관련이 있습니다.", "속도가 높을수록 전투에서 먼저 움직입니다."]]]],
	"m1": ["장비 바꾸기", [[[["txt", "공격  17", 60, 26, "ink"], ["txt", "→ 24", 130, 26, "green"], ["txt", "좋아지면 초록", 200, 16, "green"], ["txt", "나빠지면 빨강", 200, 36, "red"]],
		["무기·갑옷·장신구 가운데 하나를 고르고 Z를 누릅니다.", "가진 장비를 고르면 능력치 변화가 미리 보입니다.", "◀▶로 다른 동료의 장비를 바꿀 수 있습니다."]]]],
	"m2": ["기술", [[[["elem", "slash", 60, 30], ["elem", "fire", 80, 30], ["elem", "ice", 100, 30], ["elem", "volt", 120, 30], ["elem", "light", 140, 30], ["elem", "dark", 160, 30], ["txt", "기술마다 속성이 있다", 190, 31, "ink"]],
		["숫자는 쓰는 데 드는 기력입니다. 레벨이 오르면 늘어납니다.", "회복 기술은 여기서도 쓸 수 있습니다."]]]],
	"m3": ["도구", [[[["icon", "Items/Food/Onigiri", 70, 28], ["arr", 96, 36, 140], ["ch", "Boy", 154, 18, 3], ["txt", "+60", 214, 28, "green"]],
		["회복 도구를 고르고 Z를 누른 뒤 쓸 동료를 고릅니다.", "전투 전에 체력을 채워 두면 훨씬 편합니다.", "금색 이름은 이야기에 필요한 물건입니다."]]]],
	"m4": ["이름패", [[[["icon", "Items/Object/Paper", 70, 28], ["txt", "잊힌 사람의 이름", 100, 30, "gold"], ["txt", "10 / 12", 230, 30, "ink"]],
		["사람들에게 잊힌 이름을 모읍니다.", "못 찾은 이름을 고르면 단서가 나옵니다.", "많이 모을수록 이야기의 끝이 달라집니다."]]]],
	"m5": ["의뢰", [[[["mark", "?", "sub", 70, 42], ["txt", "파란 표시가 목적지입니다", 100, 28, "blue"]],
		["받은 의뢰와 목표 위치, 보상을 볼 수 있습니다.", "의뢰를 고르면 어디로 가야 하는지 나옵니다."]]]],
	"m6": ["도감", [[[["en", "mushroom", 70, 18, 3], ["elem", "fire", 140, 30], ["elem", "?", 156, 30], ["txt", "알아낸 약점이 기록된다", 184, 31, "ink"]],
		["싸워 본 적의 능력치와 알아낸 약점을 볼 수 있습니다."]]]],
	"save": ["저장", [[[["panel", 60, 10, 216, 22], ["txt", "자동 저장   (지역을 옮길 때마다)", 72, 15, "dim"], ["panel", 60, 38, 216, 22], ["txt", "기록 1  여울마을 · Lv 3", 72, 43, "ink"]],
		["기록 칸 세 개에 나눠 저장할 수 있습니다.", "이미 쓴 칸은 한 번 더 눌러야 덮어씁니다."]]]],
	"travel": ["등불 이동", [[[["lamp", 60, 6], ["arr", 104, 40, 220], ["lamp", 232, 6]],
		["한 번 밝힌 등불끼리는 바로 이동할 수 있습니다.", "먼 마을로 돌아갈 때 쓰세요."]]]],
	"shop": ["상점", [[[["key", "◀▶", 30, 12, "사기 / 팔기"], ["key", "▲▼", 30, 34, "물건 고르기 · 개수"], ["key", "Z", 200, 12, "결정"], ["key", "X", 200, 34, "나가기"]],
		["장비를 고르면 오른쪽에 누가 강해지는지 나옵니다.", "산 장비는 메뉴의 '장비'에서 직접 끼워야 합니다.", "회복 도구는 늘 몇 개씩 챙겨 두세요."]]]],
	"quest": ["의뢰를 받았다", [[[["mark", "?", "sub", 70, 42], ["arr", 96, 36, 150], ["icon", "Items/Object/MoneyBag", 164, 28], ["txt", "보상!", 190, 30, "gold"]],
		["의뢰는 하지 않아도 이야기를 계속할 수 있습니다.", "목적지는 파란 ?로, 자세한 내용은 메뉴의 '의뢰'에 나옵니다.", "끝내면 이름패와 좋은 물건을 얻습니다."]]]],
	"tag": ["이름패를 얻었다", [[[["icon", "Items/Object/Paper", 70, 28], ["txt", "1 / 12", 100, 30, "gold"], ["txt", "메뉴 > 이름패", 190, 30, "ink"]],
		["잊힌 사람의 이름이 적힌 패입니다.", "모은 이름은 마지막에 큰 힘이 됩니다."]]]],
	"party": ["동료가 생겼다", [[[["ch", "Boy", 80, 18, 3], ["txt", "+", 140, 32, "gold"], ["ch", "@duri", 160, 18, 3]],
		["동료는 전투에서 함께 싸웁니다.", "저마다 잘 쓰는 속성이 달라 노릴 수 있는 약점이 늘어납니다.", "메뉴에서 ◀▶로 동료의 장비도 챙겨 주세요."]]]],
	"heal": ["체력이 줄었다", [[[["bar", 0.3, 40, 34, 70], ["arr", 122, 36, 160], ["bar", 1.0, 176, 34, 70], ["key", "X", 262, 30, "메뉴"]],
		["체력은 전투가 끝나도 저절로 차지 않습니다.", "X로 메뉴를 열어 '도구'나 회복 '기술'을 쓰세요.", "가까운 등불에서 쉬면 모두 회복됩니다."]]]],
	"level": ["레벨이 올랐다", [[[["txt", "Lv 1", 90, 28, "ink"], ["arr", 130, 36, 180], ["txt", "Lv 2", 194, 28, "gold"]],
		["능력치가 오르고 때때로 새 기술을 배웁니다.", "적이 버겁다면 조금 더 싸우고 장비를 새로 맞추세요."]]]],
	"over": ["쓰러졌을 때", [[[["ch", "Boy", 150, 14, 3]],
		["전투 직전 상태로 돌아가 바로 다시 도전할 수 있습니다.", "잃는 것은 없습니다. 난이도를 낮춰도 괜찮습니다."]]]],
	# ---------------- 전투
	"battle": ["전투", [
		[[["ch", "Boy", 262, 14, 3, 2], ["en", "slime", 50, 18, 3], ["txt", "적", 66, 2, "red"], ["txt", "우리 편", 268, 2, "blue"], ["arr", 236, 42, 130]],
			["차례가 온 동료는 한 걸음 앞으로 나오고 발밑이 빛납니다.", "화면 맨 위의 '순서'는 누가 먼저 움직이는지 보여 줍니다.", "왼쪽 아래 명령창에서 ▲▼로 고르고 Z를 누르세요."]],
		[[["en", "mushroom", 40, 10, 3], ["bar", 0.7, 110, 14, 50], ["txt", "체력", 172, 9, "green"], ["shield", 2, 110, 28], ["txt", "방패  다 깎이면 무너진다", 172, 30, "blue"], ["elem", "slash", 110, 50], ["elem", "?", 124, 50], ["txt", "약점  맞히면 드러난다", 172, 51, "gold"]],
			["적 발밑에 체력, 방패, 약점이 나옵니다.", "?는 아직 모르는 약점입니다. 여러 공격을 시험해 보세요."]]]],
	"target": ["대상 고르기", [[[["en", "mouse", 40, 18, 3, 0.4], ["en", "slime", 134, 18, 3], ["box", 130, 14, 56, 54], ["txt", "선택한 적", 134, 0, "gold"], ["key", "◀▶", 226, 20, "대상 바꾸기"], ["key", "Z", 226, 42, "공격!"]],
		["금색 테두리와 이름표가 붙은 적이 지금 고른 적입니다.", "나머지는 어두워집니다. 마음이 바뀌면 X로 돌아가세요."]]]],
	"ally": ["우리 편 고르기", [[[["ch", "@duri", 60, 18, 3, 2, 0.4], ["ch", "Boy", 134, 18, 3, 2], ["box", 130, 14, 56, 54, 1], ["key", "▲▼", 226, 20, "대상 바꾸기"], ["key", "Z", 226, 42, "쓰기"]],
		["초록 테두리와 이름표가 붙은 동료에게 씁니다.", "처음에는 체력이 가장 적은 동료가 골라져 있습니다."]]]],
	"skill": ["기술 쓰기", [[[["elem", "light", 40, 28], ["txt", "섬광 베기", 60, 29, "ink"], ["txt", "4", 128, 29, "blue"], ["txt", "← 드는 기력", 142, 29, "blue"], ["tri", 246, 30], ["txt", "약점!", 262, 29, "green"]],
		["기술은 기력을 쓰는 대신 강하거나 특별한 효과가 있습니다.", "이름 앞의 색은 속성을 나타냅니다.", "초록 삼각형이 붙은 기술은 지금 적의 약점을 찌릅니다."]]]],
	"bitem": ["전투에서 도구 쓰기", [[[["icon", "Items/Food/Onigiri", 60, 28], ["txt", "회복", 84, 30, "green"], ["icon", "Items/Projectile/Bomb", 150, 28], ["txt", "적 전체 공격", 174, 30, "red"]],
		["도구를 쓰면 그 동료의 차례를 씁니다.", "쓰러진 동료는 '부름 종'으로 일으킬 수 있습니다."]]]],
	"guard": ["방어", [[[["ch", "Boy", 100, 18, 3, 2], ["txt", "피해 절반", 176, 20, "blue"], ["txt", "기력 조금 회복", 176, 40, "green"]],
		["다음 차례까지 받는 피해가 절반으로 줍니다.", "적 옆에 붉은 ! 알림이 뜨면 다음은 큰 공격입니다. 방어하세요!"]]]],
	"flee": ["도망", [[[["en", "slime", 50, 18, 3], ["ch", "Boy", 170, 18, 3, 3], ["arr", 224, 42, 280]],
		["전투에서 달아납니다. 실패하면 차례를 잃습니다.", "강한 우두머리와의 싸움에서는 도망칠 수 없습니다."]]]],
	"weak": ["약점과 방패", [[[["shield", 2, 60, 28], ["arr", 84, 36, 120], ["shield", 1, 132, 28], ["arr", 156, 36, 192], ["shield", -1, 204, 28], ["txt", "무너짐!", 230, 30, "gold"]],
		["알아낸 약점은 ? 대신 글자로 드러나고 계속 기억됩니다.", "약점을 맞힐 때마다 방패가 1씩 깎입니다.", "방패가 다 깎이면 무너져 한동안 못 움직이고, 피해를 1.7배로 받습니다."]]]],
	"break": ["적이 무너졌다", [[[["en", "slime", 60, 18, 3, 0.6], ["shield", -1, 126, 34], ["txt", "움직이지 못한다", 160, 18, "blue"], ["txt", "받는 피해 1.7배", 160, 38, "gold"]],
		["무너진 적은 한동안 움직이지 못하고 큰 피해를 받습니다.", "모아 둔 불씨와 강한 기술을 지금 쏟아부으세요!"]]]],
	"boost": ["불씨 강화", [[[["bp", 3, 0, 40, 34], ["key", "▶", 110, 28, ""], ["bp", 3, 2, 140, 34], ["txt", "공격 x3", 214, 28, "gold"]],
		["불씨는 차례마다 하나씩, 5개까지 모입니다. 태운 다음 차례에는 모이지 않습니다.", "명령을 고르기 전에 ▶를 누르면 한 번에 3개까지 태웁니다.", "공격은 횟수가 늘고, 기술은 강해집니다."]]]],
	"status": ["상태 이상", [[[["ch", "Boy", 60, 18, 3, 2], ["txt", "독  화상", 124, 14, "green"], ["txt", "차례마다 체력이 준다", 196, 14, "ink"], ["txt", "암흑  기절", 124, 34, "blue"], ["txt", "빗나감 · 못 움직임", 196, 34, "ink"]],
		["걸린 상태는 몸 옆에 이름만 나옵니다. '+'는 더 있다는 뜻입니다.", "남은 차례는 명령이나 대상을 고를 때 창 위에 나옵니다.", "시간이 지나면 풀리고, 나쁜 상태는 '정화수'로 없앨 수 있습니다."]],
		[[["txt", "공↑ 공↓", 20, 10, "gold"], ["txt", "주는 피해", 80, 10, "ink"], ["txt", "방↑ 방↓", 20, 30, "gold"], ["txt", "받는 피해", 80, 30, "ink"], ["txt", "속↑ 속↓", 20, 50, "gold"], ["txt", "움직이는 순서", 80, 50, "ink"],
			["txt", "재생", 180, 10, "green"], ["txt", "차례마다 회복", 210, 10, "ink"], ["txt", "도발", 180, 30, "blue"], ["txt", "적이 이쪽을 노린다", 210, 30, "ink"], ["txt", "봉인", 180, 50, "red"], ["txt", "기술 하나를 못 쓴다", 210, 50, "ink"]],
			["↑는 좋아진 것, ↓는 나빠진 것입니다.", "'방↓'에 걸린 적은 피해를 더 받습니다. 먼저 걸고 때리세요."]]]],
	"boss": ["우두머리", [[[["txt", "체력이 줄면", 60, 28, "ink"], ["arr", 128, 36, 170], ["txt", "약점과 기술이 바뀐다!", 184, 28, "red"]],
		["우두머리는 싸우는 도중 약점과 공격이 바뀝니다.", "방패가 두꺼우니 여러 동료로 약점을 노리세요.", "붉은 ! 알림은 다음 큰 행동과 막는 법을 미리 알려 줍니다."]]]],
	# ---------------- 퍼즐
	"torch": ["횃불 켜기", [[[["spr", "Backgrounds/Tilesets/TilesetDungeon", 64, 48, 16, 16, 70, 14, 3], ["arr", 124, 40, 160], ["spr", "Backgrounds/Tilesets/TilesetDungeon", 48, 48, 16, 16, 174, 14, 3]],
		["횃불 앞에서 Z를 누르면 불이 붙습니다.", "정해진 순서대로 켜야 문이 열립니다.", "입구의 비석에 순서의 단서가 있습니다."]]]],
	"block": ["돌 밀기", [[[["ch", "Boy", 60, 18, 3, 3], ["spr", "Backgrounds/Tilesets/TilesetHouse", 32, 288, 16, 16, 112, 18, 3], ["arr", 168, 42, 206], ["spr", "Backgrounds/Tilesets/TilesetDungeon", 0, 16, 16, 16, 220, 18, 3]],
		["돌을 향해 계속 걸으면 한 칸씩 밀립니다. 당길 수는 없습니다.", "붉은 단추마다 돌을 올리면 문이 열립니다.", "막히면 방을 나갔다 들어오세요. 처음으로 돌아갑니다."]]]],
	"ice": ["얼음 바닥", [[[["ch", "Boy", 50, 18, 3, 3], ["arr", 104, 42, 230], ["spr", "Backgrounds/Tilesets/TilesetNature", 144, 224, 32, 32, 246, 8, 2]],
		["얼음에 올라서면 무언가에 부딪힐 때까지 미끄러집니다.", "멈출 바위를 먼저 보고 방향을 고르세요."]]]],
	"lever": ["구슬과 문", [[[["spr", "Backgrounds/Tilesets/TilesetDungeon", 64, 32, 16, 16, 70, 14, 3], ["key", "Z", 128, 30, ""], ["arr", 152, 38, 190], ["spr", "Backgrounds/Tilesets/TilesetDungeon", 96, 32, 16, 16, 204, 14, 3]],
		["구슬 앞에서 Z를 누르면 색이 바뀝니다.", "색에 따라 열린 문은 닫히고 닫힌 문은 열립니다.", "길이 막히면 구슬을 다시 눌러 보세요."]]]],
	"tele": ["빛의 고리", [[[["spr", "FX/Magic/Circle/SpriteSheetSpark2", 32, 0, 32, 32, 60, 4, 2], ["arr", 140, 38, 200], ["spr", "FX/Magic/Circle/SpriteSheetSpark2", 32, 0, 32, 32, 214, 4, 2]],
		["고리를 밟으면 짝이 되는 고리로 옮겨집니다.", "다시 밟으면 돌아옵니다. 어디로 가는지 하나씩 확인하세요."]]]],
	"quiz": ["묻는 석상", [[[["spr", "Backgrounds/Tilesets/TilesetHouse", 80, 304, 32, 32, 130, 4, 2]],
		["세 석상이 지금까지의 이야기를 묻습니다.", "모두 맞히면 문이 열립니다. 틀려도 다시 답할 수 있습니다."]]]],
}

var id := ""
var page := 0
var t := 0.0
var again := false      # 도움말에서 다시 보는 중
var topic := false      # 묶음이 아니라 주제 하나만

## 도움말 목록: 본 묶음 먼저, 그다음 주제별. 퍼즐은 그곳에 가 본 뒤에 보인다
const PUZZLE := {"torch": "shrine", "block": "ruins1", "ice": "icecave", "lever": "lava1", "tele": "tower1", "quiz": "tower2"}
static func help_list() -> Array:
	var out := []
	for k in GROUPS: if G.f("tut_" + k): out.append("*" + k)
	for k in DATA: if not PUZZLE.has(k) or G.f("tip_" + PUZZLE[k]): out.append(k)
	return out

static func help_name(k: String) -> String:
	return "%s 설명 (%d쪽)" % [GROUPS[k.substr(1)][0], GROUPS[k.substr(1)][1].reduce(func(a, x): return a + DATA[x][1].size(), 0)] if k[0] == "*" else DATA[k][0]

## [제목, 그림, 설명] 쪽 목록
var pages: Array = []

func _ready() -> void:
	for k in ([id] if topic else GROUPS[id][1]):
		for pg in (TOUCH if G.touch and k == "start" else DATA[k][1]): pages.append([DATA[k][0], pg[0], pg[1]])

func run(_m) -> Variant:
	Snd.sfx("page")
	while true:
		await get_tree().process_frame
		if t < 0.25: continue        # 연타로 그냥 넘어가지 않도록
		if G.hit("back"): break
		var d := 1 if G.hit("ok") or G.nav("right") else (-1 if G.nav("left") and page > 0 else 0)
		if d == 0: continue
		if page + d >= pages.size(): break
		page += d
		t = 0.0
		Snd.sfx("page")
	Snd.sfx("ok")
	return null

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

const COLS := {"ink": UI.INK, "gold": UI.GOLD, "blue": UI.BLUE, "green": UI.GREEN, "red": UI.RED, "dim": UI.DIM}

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.02, 0.015, 0.05, 0.74))
	var pg: Array = pages[page]
	UI.panel(self, Rect2(56, 20, 368, 230), 1.0, true)
	UI.text(self, Vector2(70, 29), pg[0], UI.GOLD, 0, 0, UI.big())
	UI.text(self, Vector2(260, 32), "도움말" if again else GROUPS[id][0], UI.DIM, 2, 150, UI.small())
	draw_rect(Rect2(68, 50, 344, 78), Color("0e0b18"))
	draw_rect(Rect2(69, 51, 342, 76), Color("2f2946"))
	for a in pg[1]: _art(a, Vector2(68, 53))
	var y := 137.0
	for s in pg[2]:
		draw_rect(Rect2(72, y + 5, 3, 3), UI.GOLD)
		for l in UI.wrap(UI.keys(s), 326):
			UI.text(self, Vector2(82, y), l)
			y += 16
		y += 4
	var last := page + 1 >= pages.size()
	UI.keyhint(self, Vector2(70, 231), [["Z", "알겠어요" if last else "다음"]] + ([["◀", "이전"]] if page > 0 else []) + ([["X", "건너뛰기"]] if not last else []))
	if pages.size() > 1:
		for k in pages.size(): draw_circle(Vector2(406 - (pages.size() - 1 - k) * 11, 237), 3, UI.GOLD if k == page else Color("4a4060"))

func _art(a: Array, o: Vector2) -> void:
	var fr := int(t * 5) % 4
	match a[0]:
		"ch":
			var nm: String = DB.HEROES[a[1].substr(1)].spr if a[1].begins_with("@") else a[1]
			var k: float = a[4]
			var m: float = a[6] if a.size() > 6 else 1.0
			draw_texture_rect_region(DB.chsheet(nm), Rect2(o + Vector2(a[2], a[3]), Vector2(16, 16) * k), Rect2((a[5] if a.size() > 5 else 0) * 16, fr * 16, 16, 16), Color(m, m, m))
		"en":
			var m: float = a[5] if a.size() > 5 else 1.0
			draw_texture_rect_region(DB.enemy_sheet(a[1]), Rect2(o + Vector2(a[2], a[3]), Vector2(16, 16) * a[4]), Rect2(48, fr * 16, 16, 16), Color(m, m, m))
		"key": UI.keyhint(self, o + Vector2(a[2], a[3]), [[a[1], a[4]]])
		"txt": UI.text(self, o + Vector2(a[2], a[3]), a[1], COLS[a[4]])
		"icon": UI.icon(self, a[1], Rect2(o + Vector2(a[2], a[3]), Vector2(18, 18)))
		"spr": draw_texture_rect_region(DB.tex(a[1]), Rect2(o + Vector2(a[6], a[7]), Vector2(a[4], a[5]) * a[8]), Rect2(a[2], a[3], a[4], a[5]))
		"lamp":
			for r in [26, 18]: draw_circle(o + Vector2(a[1] + 16, a[2] + 20), r, Color(1, 0.75, 0.35, 0.12))
			draw_texture_rect_region(DB.tex(MapB.T + "TilesetElement"), Rect2(o + Vector2(a[1], a[2]), Vector2(32, 64)), Rect2(96, 48, 16, 32))
		"shield": UI.shield(self, o + Vector2(a[2], a[3]), a[1], a[1] < 0)
		"elem": UI.elem(self, a[1] if a[1] != "?" else "slash", o + Vector2(a[2], a[3]), a[1] != "?")
		"bp":
			for k in 5:
				var c := o + Vector2(a[3] + k * 12, a[4])
				draw_circle(c, 5, Color("0c0a14"))
				draw_circle(c, 4, (Color("ff6a3c") if k >= a[1] - a[2] else Color("ffc45a")) if k < a[1] else Color("4a4060"))
		"arr":
			var x0: float = o.x + a[1]
			var x1: float = o.x + a[3]
			var y: float = o.y + a[2]
			var s := signf(x1 - x0)
			draw_rect(Rect2(minf(x0, x1), y - 1, absf(x1 - x0), 3), UI.GOLD)
			draw_colored_polygon(PackedVector2Array([Vector2(x1, y - 5), Vector2(x1, y + 6), Vector2(x1 + 8 * s, y + 0.5)]), UI.GOLD)
		"mark":
			var g := Guide.new()
			var col: Color = {"main": Guide.MAIN, "sub": Guide.SUB, "give": Guide.GIVE}[a[2]]
			g.paint(self, o + Vector2(a[3], a[4] + roundf(sin(t * 6) * 2)), a[1], col)
			g.free()
		"box": UI.bracket(self, Rect2(o + Vector2(a[1], a[2]), Vector2(a[3], a[4])), UI.GREEN if a.size() > 5 else UI.GOLD)
		"bar": UI.bar(self, Rect2(o + Vector2(a[2], a[3]), Vector2(a[4], 4)), a[1], UI.hp_col(a[1]))
		"panel": UI.panel(self, Rect2(o + Vector2(a[1], a[2]), Vector2(a[3], a[4])))
		"tri": draw_colored_polygon(PackedVector2Array([o + Vector2(a[1], a[2] + 8), o + Vector2(a[1] + 9, a[2] + 8), o + Vector2(a[1] + 4.5, a[2])]), UI.GREEN)