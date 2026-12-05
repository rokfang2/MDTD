extends RefCounted

# Primeira fase em CENAS CONECTADAS, no estilo Hollow Knight: a trilha é um
# grafo de salas; andar até a borda de uma sala transita (fade) para a sala
# vizinha — o druida aparece no lado esquerdo ao avançar e no lado direito
# ao voltar. Portas verticais (zonas) ligam salas por cima/por baixo.
# O grafo NÃO é uma linha: há um ciclo (galerias -> jardim_alto -> copas ->
# galerias), uma sala opcional (fungo, poço em poco) e uma sala escondida
# (nicho, poço em copas, com a memória canopy). O portal fica no fim da
# última sala (vestibulo). Cada sala tem geometria própria (chão, galhos,
# inimigos, memórias) em coordenadas locais, altura 720.
# Regras que o desenho respeita: cadeia de chão contínua (degraus <= 90px,
# vãos <= 130px, fundo <= 650), galhos com largura <= 840px, escadas de
# galho em degraus de 76px, saltos de 109px do druida (pulo + corrida, sem
# dash) nas duas direções. Os pontos de salto do percurso principal de cada
# sala e os laços de rota alta incluem um ponto em cada mudança de altura —
# o caminhador (testes/simulador) pula uma vez por segmento.
# CONTINUIDADE entre salas (o jogador sente a costura): a altura do chão
# na saída de borda é a mesma na entrada do outro lado; poços são shafts
# com paredes e o gatilho fica no FUNDO (o druida cai ~110px antes de
# teleportar); quem desce aparece CAINDO do topo da sala de baixo, no
# mesmo x do shaft, com a boca do poço no teto ("ceiling"); quem sobe
# escala galhos até o topo e aparece SUBINDO ao lado da boca do poço;
# portas no alto têm escadaria no chão da sala de cima, no mesmo x.
# "spawn_vy" é a velocidade vertical de chegada (positiva = caindo,
# negativa = subindo); sem ela o druida chega parado.

const REGIONS = [
	{"name":"Reino Verdejante","start":0.0,"end":2172.0},
	{"name":"Travessia de Raízes","start":2172.0,"end":4344.0},
	{"name":"Descida da Rede","start":4344.0,"end":6516.0},
	{"name":"Galerias de Seiva","start":6516.0,"end":8688.0},
	{"name":"Copas Antigas","start":8688.0,"end":10860.0},
	{"name":"Vestíbulo do Ninho","start":10860.0,"end":13032.0}
]

# Campos de cada sala: id, name (rótulo do mapa/HUD), region (índice em
# REGIONS), theme (garden/fungal/ruins, escolhe o fundo), width, bg (fundo
# da sala, com fallback gracioso se o PNG ainda não foi subido), platform_
# style ("root" = galhos de raiz, "stone" = plataforma de pedra),
# ground/branches (Rect2 locais), ceiling (teto com boca de poço, só
# fungo/nicho — sólidos como chão, desenhados como solo, fora da cadeia
# de chão), enemies ([x,y,"kind"] — a ordem global
# dos tipos é a histórica, só reposicionada entre as salas), memories
# ([{"id","pos","text"}] — mesmos 8 ids), lotus (Vector2 ou null),
# portal (só vestibulo), exits ({"trigger":"left"/"right"/"zone",
# "zone":Rect2 só para zone, "to":id, "spawn":Vector2, "facing":float,
# "spawn_vy":float opcional — velocidade vertical de chegada}),
# jumps ({"right":[...],"left":[...]} pontos de salto do percurso
# principal), loops (rotas altas, [{"id","memory","points":[Vector2]}]),
# map_rect (caixa no mapa do Tab).
const ROOMS = [
	{
		"id":"entrada","name":"Entrada Verdejante","region":0,"theme":"garden","width":1280.0,
		"bg":"res://assets/textures/room_bg_garden.png","platform_style":"root",
		"ground":[Rect2(-100,490,760,250),Rect2(660,444,320,300),Rect2(980,506,400,250)],
		"branches":[Rect2(280,414,160,20),Rect2(440,338,160,20),Rect2(600,262,360,20),Rect2(960,338,160,20),Rect2(1120,414,160,20)],
		"enemies":[[400,490,"scout"],[820,444,"scout"]],
		"memories":[{"id":"roots","pos":Vector2(820,444),"text":"SEIVA FOSSILIZADA\nAs raízes desceram além de onde a luz alcança. Não procuravam água. Procuravam mais terra."}],
		"lotus":null,"portal":false,
		"exits":[{"trigger":"right","to":"ponte","spawn":Vector2(80,506),"facing":1.0}],
		"jumps":{"right":[630.0],"left":[1010.0]},
		"loops":[{"id":"verde_high","memory":"roots","points":[Vector2(130,490),Vector2(360,414),Vector2(520,338),Vector2(700,262),Vector2(900,262),Vector2(1040,338),Vector2(1200,414),Vector2(1040,506)]}],
		"map_rect":Rect2(0,100,120,90)
	},
	{
		"id":"ponte","name":"Ponte Viva","region":1,"theme":"garden","width":1920.0,
		"bg":"res://assets/textures/room_bg_garden.png","platform_style":"root",
		"ground":[Rect2(-100,506,600,300),Rect2(500,450,400,350),Rect2(900,506,500,300),Rect2(1400,466,300,340),Rect2(1700,506,320,300)],
		"branches":[Rect2(200,430,180,20),Rect2(380,360,180,20),Rect2(560,282,700,20),Rect2(1260,360,190,20),Rect2(1450,430,180,20)],
		"enemies":[[300,506,"scout"],[1100,506,"scout"],[1550,466,"spitter"]],
		"memories":[
			{"id":"border","pos":Vector2(400,506),"text":"REGISTRO DE FRONTEIRA\nEles não nos seguiram até a superfície. Ficaram lá embaixo, protegendo o que já era deles."},
			{"id":"bridge","pos":Vector2(900,282),"text":"A PONTE VIVA\nPor cima, o vento. Por baixo, a seiva. A Rede reconhece os passos em ambos os caminhos."}
		],
		"lotus":Vector2(700,450),"portal":false,
		"exits":[
			{"trigger":"left","to":"entrada","spawn":Vector2(1200,506),"facing":-1.0},
			{"trigger":"right","to":"poco","spawn":Vector2(80,506),"facing":1.0}
		],
		"jumps":{"right":[470.0,1370.0],"left":[1750.0,950.0,470.0]},
		"loops":[{"id":"ponte_viva","memory":"bridge","points":[Vector2(110,506),Vector2(290,430),Vector2(470,360),Vector2(900,282),Vector2(1350,360),Vector2(1500,430),Vector2(1680,466)]}],
		"map_rect":Rect2(130,100,170,90)
	},
	{
		"id":"poco","name":"Poço da Rede","region":2,"theme":"fungal","width":1920.0,
		"bg":"res://assets/textures/room_bg_fungal.png","platform_style":"root",
		"ground":[Rect2(-100,506,400,300),Rect2(300,530,280,300),Rect2(580,578,280,300),Rect2(860,650,180,250),Rect2(1130,650,180,250),Rect2(1310,578,280,300),Rect2(1590,506,430,300)],
		"branches":[Rect2(150,430,190,20),Rect2(340,354,190,20),Rect2(530,278,700,20),Rect2(1230,354,190,20),Rect2(1420,430,190,20)],
		"enemies":[[200,506,"scout"],[700,578,"spitter"],[1600,506,"scout"]],
		"memories":[{"id":"echo","pos":Vector2(900,278),"text":"O HOSPEDEIRO\nA formiga ainda caminha. Mas os fios dourados em suas costas escolhem a direção."}],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"left","to":"ponte","spawn":Vector2(1840,506),"facing":-1.0},
			{"trigger":"right","to":"galerias","spawn":Vector2(80,506),"facing":1.0},
			{"trigger":"zone","zone":Rect2(1040,760,90,120),"to":"fungo","spawn":Vector2(1085,90),"facing":1.0,"spawn_vy":300.0}
		],
		"jumps":{"right":[270.0,550.0,730.0,1010.0,1280.0,1560.0],"left":[1160.0,890.0,610.0,330.0]},
		"loops":[{"id":"poco_alto","memory":"echo","points":[Vector2(60,506),Vector2(240,430),Vector2(430,354),Vector2(900,278),Vector2(1320,354),Vector2(1510,430),Vector2(1700,506)]}],
		"map_rect":Rect2(310,100,170,110)
	},
	{
		"id":"fungo","name":"Câmara Fúngica","region":2,"theme":"fungal","width":1280.0,
		"bg":"res://assets/textures/room_bg_fungal.png","platform_style":"root",
		"ground":[Rect2(-100,590,1380,200)],
		"ceiling":[Rect2(860,0,180,40),Rect2(1130,0,180,40)],
		"branches":[Rect2(300,514,220,20),Rect2(530,438,220,20),Rect2(750,362,220,20),Rect2(950,286,220,20),Rect2(950,210,180,20)],
		"enemies":[[400,590,"spitter"],[640,438,"fly"]],
		"memories":[],
		"lotus":null,"portal":false,
		"exits":[{"trigger":"zone","zone":Rect2(1040,60,90,100),"to":"poco","spawn":Vector2(1145,600),"facing":1.0,"spawn_vy":-620.0}],
		"jumps":{"right":[],"left":[]},
		"loops":[{"id":"fungo_subida","memory":"","points":[Vector2(210,590),Vector2(440,514),Vector2(640,438),Vector2(860,362),Vector2(1060,286),Vector2(1040,210)]}],
		"map_rect":Rect2(310,220,120,70)
	},
	{
		"id":"galerias","name":"Galerias de Seiva","region":3,"theme":"ruins","width":1920.0,
		"bg":"res://assets/textures/room_bg_ruins.png","platform_style":"stone",
		"ground":[Rect2(-100,506,320,300),Rect2(220,578,280,300),Rect2(500,650,500,250),Rect2(1000,578,240,300),Rect2(1240,650,420,250),Rect2(1660,578,360,300)],
		"branches":[Rect2(150,430,220,20),Rect2(370,354,220,20),Rect2(590,278,500,20),Rect2(800,202,160,20),Rect2(1090,278,420,20),Rect2(1510,354,220,20),Rect2(1600,506,250,20),Rect2(1730,430,200,20),Rect2(700,430,200,20)],
		"enemies":[[750,278,"fly"],[1180,578,"scout"],[1750,578,"scout"]],
		"memories":[{"id":"sap","pos":Vector2(1200,278),"text":"GALERIAS DE SEIVA\nAs raízes guardaram a água no fundo. Acima delas, a antiga passagem ainda liga as duas margens."}],
		"lotus":Vector2(300,578),"portal":false,
		"exits":[
			{"trigger":"left","to":"poco","spawn":Vector2(1840,506),"facing":-1.0},
			{"trigger":"right","to":"copas","spawn":Vector2(80,578),"facing":1.0},
			{"trigger":"zone","zone":Rect2(820,80,140,100),"to":"jardim_alto","spawn":Vector2(955,380),"facing":1.0,"spawn_vy":-620.0}
		],
		"jumps":{"right":[190.0,470.0,970.0,1210.0,1630.0],"left":[1690.0,1270.0,1030.0,530.0,250.0]},
		"loops":[
			{"id":"galerias_oeste","memory":"sap","points":[Vector2(60,506),Vector2(260,430),Vector2(480,354),Vector2(700,278)]},
			{"id":"galerias_leste","memory":"sap","points":[Vector2(1940,578),Vector2(1640,506),Vector2(1850,430),Vector2(1620,354),Vector2(1300,278)]}
		],
		"map_rect":Rect2(490,100,170,90)
	},
	{
		"id":"jardim_alto","name":"Jardim Suspenso","region":4,"theme":"garden","width":1920.0,
		"bg":"res://assets/textures/room_bg_garden.png","platform_style":"root",
		"ground":[Rect2(-100,430,500,300),Rect2(400,354,240,340),Rect2(740,354,60,340),Rect2(800,430,60,300),Rect2(950,430,350,300),Rect2(1300,354,400,340),Rect2(1700,430,320,300)],
		"branches":[Rect2(450,300,200,20),Rect2(1350,300,200,20)],
		"enemies":[],
		"memories":[],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"zone","zone":Rect2(860,540,90,120),"to":"galerias","spawn":Vector2(890,120),"facing":-1.0,"spawn_vy":300.0},
			{"trigger":"zone","zone":Rect2(640,470,100,120),"to":"copas","spawn":Vector2(690,120),"facing":1.0,"spawn_vy":300.0}
		],
		"jumps":{"right":[],"left":[950.0]},
		"loops":[],
		"map_rect":Rect2(490,0,170,80)
	},
	{
		"id":"copas","name":"Copas Antigas","region":4,"theme":"garden","width":1920.0,
		"bg":"res://assets/textures/room_bg_garden.png","platform_style":"root",
		"ground":[Rect2(-100,578,380,340),Rect2(280,578,340,300),Rect2(620,650,180,250),Rect2(890,650,220,250),Rect2(1110,578,340,300),Rect2(1450,506,300,340),Rect2(1750,450,270,340)],
		"branches":[Rect2(60,500,180,20),Rect2(120,430,220,20),Rect2(340,354,220,20),Rect2(560,278,700,20),Rect2(600,202,160,20),Rect2(1260,220,240,20),Rect2(1500,354,230,20),Rect2(1730,430,230,20)],
		"enemies":[[400,578,"spitter"],[1150,578,"scout"],[1600,506,"spitter"]],
		"memories":[{"id":"rings","pos":Vector2(1380,220),"text":"ANÉIS DAS COPAS\nCada camada cresceu em torno de uma ausência. A floresta lembra o espaço que os antigos deixaram."}],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"left","to":"galerias","spawn":Vector2(1840,578),"facing":-1.0},
			{"trigger":"right","to":"vestibulo","spawn":Vector2(80,450),"facing":1.0},
			{"trigger":"zone","zone":Rect2(620,80,140,100),"to":"jardim_alto","spawn":Vector2(750,304),"facing":-1.0,"spawn_vy":-620.0},
			{"trigger":"zone","zone":Rect2(800,760,90,120),"to":"nicho","spawn":Vector2(845,90),"facing":1.0,"spawn_vy":300.0}
		],
		"jumps":{"right":[490.0,770.0,1080.0,1420.0,1690.0],"left":[1480.0,1140.0,920.0,650.0]},
		"loops":[{"id":"copas_alto","memory":"rings","points":[Vector2(30,578),Vector2(150,500),Vector2(230,430),Vector2(450,354),Vector2(900,278),Vector2(1190,278),Vector2(1380,220)]}],
		"map_rect":Rect2(670,100,170,90)
	},
	{
		"id":"nicho","name":"Nicho Suspenso","region":4,"theme":"garden","width":1280.0,
		"bg":"res://assets/textures/room_bg_garden.png","platform_style":"root",
		"ground":[Rect2(-100,590,1380,200)],
		"ceiling":[Rect2(620,0,180,40),Rect2(890,0,180,40)],
		"branches":[Rect2(150,490,200,20),Rect2(400,514,220,20),Rect2(530,438,220,20),Rect2(750,362,220,20),Rect2(755,286,180,20),Rect2(755,210,180,20)],
		"enemies":[],
		"memories":[{"id":"canopy","pos":Vector2(300,490),"text":"SOBRE AS COPAS\nA trilha dos sentinelas contorna as raízes. Todos os caminhos voltam à floresta."}],
		"lotus":null,"portal":false,
		"exits":[{"trigger":"zone","zone":Rect2(800,60,90,100),"to":"copas","spawn":Vector2(905,600),"facing":1.0,"spawn_vy":-620.0}],
		"jumps":{"right":[],"left":[]},
		"loops":[{"id":"nicho_subida","memory":"canopy","points":[Vector2(60,590),Vector2(300,490),Vector2(440,514),Vector2(640,438),Vector2(860,362),Vector2(845,286),Vector2(845,210)]}],
		"map_rect":Rect2(670,220,120,70)
	},
	{
		"id":"vestibulo","name":"Vestíbulo do Ninho","region":5,"theme":"ruins","width":2560.0,
		"bg":"res://assets/textures/room_bg_ruins.png","platform_style":"stone",
		"ground":[Rect2(-100,450,360,360),Rect2(260,530,300,340),Rect2(560,610,420,280),Rect2(980,530,320,340),Rect2(1300,450,300,360),Rect2(1600,506,1060,340)],
		"branches":[Rect2(60,374,230,20),Rect2(230,298,220,20),Rect2(400,222,350,20),Rect2(600,298,470,20),Rect2(870,222,330,20),Rect2(1150,298,230,20),Rect2(1320,374,240,20),Rect2(1460,430,240,20)],
		"enemies":[[750,298,"fly"],[700,610,"scout"],[1450,450,"scout"],[1950,506,"spitter"],[2300,506,"scout"]],
		"memories":[{"id":"threshold","pos":Vector2(820,298),"text":"ANTES DO NINHO\nQuem chegou por baixo ouviu a Rede primeiro. Quem voltou por cima aprendeu a distinguir suas vozes."}],
		"lotus":Vector2(1700,506),"portal":true,
		"exits":[{"trigger":"left","to":"copas","spawn":Vector2(1840,450),"facing":-1.0}],
		"jumps":{"right":[230.0,530.0,950.0,1270.0,1570.0],"left":[1630.0,1330.0,1010.0,590.0,290.0]},
		"loops":[{"id":"vestibulo_alto","memory":"threshold","points":[Vector2(40,450),Vector2(160,374),Vector2(330,298),Vector2(550,222),Vector2(710,222),Vector2(830,298),Vector2(990,222),Vector2(1260,298),Vector2(1440,374),Vector2(1580,430),Vector2(1760,506)]}],
		"map_rect":Rect2(850,100,230,90)
	}
]

static func room(id: String) -> Dictionary:
	for r in ROOMS:
		if r["id"] == id:
			return r
	return {}

static func room_ids() -> Array:
	var ids: Array = []
	for r in ROOMS:
		ids.append(r["id"])
	return ids

static func all_memories() -> Array:
	var out: Array = []
	for r in ROOMS:
		for m in r["memories"]:
			out.append({"id": m["id"], "room": r["id"], "pos": m["pos"], "text": m["text"]})
	return out

static func all_lotuses() -> Array:
	var out: Array = []
	for r in ROOMS:
		if r["lotus"] != null:
			out.append({"room": r["id"], "pos": r["lotus"]})
	return out

static func all_enemies() -> Array:
	var out: Array = []
	for r in ROOMS:
		for e in r["enemies"]:
			out.append({"room": r["id"], "x": e[0], "y": e[1], "kind": e[2]})
	return out
