extends RefCounted
## Parte 5 · O Centro (a raiz de tudo) → Amanita, Mãe de Todos os Sonhos (sinestesia, chefe final).
## Salas no mesmo formato da parte 4 (scripts/parte4/level_mercado.gd). O que a trilha ensina:
##  - Anéis do Micélio ("delirio"): o corpo do druida cresce e encolhe na tela, mas a SOMBRA nos
##    pés mostra o tamanho real (o hitbox não muda). Confie no peso, não nos olhos;
##  - Salão dos Ecos ("eco"): pulos, dashes e golpes feitos 3 s atrás se repetem sozinhos. O golpe
##    repetido acontece no lugar original (um eco fantasma que também acerta);
##  - Câmara da Oxalis (secreta): uma tábua podre sobre um poço nas Raízes Entrelaçadas leva à
##    5ª flor, a Oxalis Roxa, que telegrafa os ecos (GDD §6).
## Regras de altura iguais às das outras fases; conferidas por tools/verify_rooms.py.

const REGIONS = [
	{"name":"Borda da Raiz","start":0.0,"end":1.0},
	{"name":"Anéis do Micélio","start":1.0,"end":2.0},
	{"name":"Salão dos Ecos","start":2.0,"end":3.0},
	{"name":"Raízes Entrelaçadas","start":3.0,"end":4.0},
	{"name":"Câmara da Oxalis","start":4.0,"end":5.0},
	{"name":"Coração da Rede","start":5.0,"end":6.0},
]
const START_ROOM = "borda"
const START = Vector2(130, 506)

const ROOMS = [
	{
		"id":"borda","name":"Borda da Raiz","region":0,"width":1280.0,"theme":"raiz",
		"ground":[Rect2(-100,506,560,300),Rect2(460,450,360,350),Rect2(820,506,560,300)],
		"props":[
			{"rect":Rect2(300,430,140,20),"kind":"chapeu","why":"degrau de chapéu até a primeira semente"},
			{"rect":Rect2(560,374,180,20),"kind":"chapeu","why":"a primeira semente (memória) no alto"},
		],
		"enemies":[[1000,506,"scout"]],
		"memories":[{"id":"c5_semente","object":"semente","pos":Vector2(650,374),"text":"A PRIMEIRA SEMENTE\nAntes do reino, só havia a Rede. A primeira semente caiu aqui, e a Rede a alimentou."}],
		"lotus":null,"portal":false,
		"exits":[{"trigger":"right","to":"aneis","spawn":Vector2(80,506),"facing":1.0}],
		"map_rect":Rect2(0,110,120,80)
	},
	{
		"id":"aneis","name":"Anéis do Micélio","region":1,"width":1920.0,"theme":"aneis","delirio":true,
		"ground":[Rect2(-100,506,600,300),Rect2(500,450,400,350),Rect2(900,506,400,300),Rect2(1300,578,300,230),Rect2(1600,506,420,300)],
		"props":[
			{"rect":Rect2(620,374,160,20),"kind":"chapeu","why":"subida aos anéis altos"},
			{"rect":Rect2(820,298,200,20),"kind":"chapeu","why":"anéis do micélio (memória): o corpo parece grande demais, a sombra diz que cabe"},
			{"rect":Rect2(1060,374,140,20),"kind":"chapeu","why":"descida"},
		],
		"enemies":[[1150,506,"scout"],[1450,578,"spitter"],[700,250,"fly"]],
		"memories":[{"id":"c5_anel","object":"anel","pos":Vector2(920,298),"text":"ANÉIS DO MICÉLIO\nCada anel é uma estação. Nos mais novos, o micélio recua. Alguém o empurrou para cá."}],
		"lotus":Vector2(200,506),"portal":false,
		"exits":[
			{"trigger":"left","to":"borda","spawn":Vector2(1200,506),"facing":-1.0},
			{"trigger":"right","to":"ecos","spawn":Vector2(80,506),"facing":1.0},
		],
		"map_rect":Rect2(130,110,170,80)
	},
	{
		"id":"ecos","name":"Salão dos Ecos","region":2,"width":1920.0,"theme":"aneis","eco":true,
		"ground":[Rect2(-100,506,500,300),Rect2(400,578,300,230),Rect2(700,650,500,170),Rect2(1200,578,300,230),Rect2(1500,506,520,300)],
		"props":[
			{"rect":Rect2(300,430,140,20),"kind":"chapeu","why":"rota alta sobre o fosso"},
			{"rect":Rect2(480,354,180,20),"kind":"chapeu","why":"rota alta"},
			{"rect":Rect2(700,278,260,20),"kind":"raiz","why":"o que se repete (memória): um pulo a mais aqui derruba"},
			{"rect":Rect2(1260,354,140,20),"kind":"chapeu","why":"descida"},
			{"rect":Rect2(1430,430,140,20),"kind":"chapeu","why":"descida"},
		],
		"planks":[Rect2(980,278,100,20),Rect2(1110,278,100,20)],
		"enemies":[[850,650,"scout"],[1100,650,"scout"],[1300,578,"spitter"]],
		"memories":[
			{"id":"c5_eco","object":"eco","pos":Vector2(830,278),"text":"O QUE SE REPETE\nUma voz conta a mesma história duas vezes. Na primeira, as plantas fogem. Na segunda, as plantas avançam."},
			{"id":"c5_pacto","object":"pacto","pos":Vector2(960,650),"text":"PACTO DE FRONTEIRA\nDuas assinaturas: uma folha e um chapéu. A folha foi riscada depois, com outra tinta."},
		],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"left","to":"aneis","spawn":Vector2(1840,506),"facing":-1.0},
			{"trigger":"right","to":"raizes","spawn":Vector2(80,506),"facing":1.0},
		],
		"map_rect":Rect2(310,110,170,90)
	},
	{
		"id":"raizes","name":"Raízes Entrelaçadas","region":3,"width":1920.0,"theme":"raiz",
		"ground":[Rect2(-100,506,600,300),Rect2(500,578,340,230),Rect2(930,578,300,230),Rect2(1230,506,790,300)],
		"props":[
			{"rect":Rect2(420,280,200,20),"kind":"raiz","why":"mapa do reino (memória), só pelo elevador de raiz"},
			{"rect":Rect2(1000,502,120,20),"kind":"chapeu","why":"degrau de volta ao chão alto"},
		],
		# Elevador de raiz: sobe até a plataforma do mapa.
		"movers":[{"rect":Rect2(290,430,120,20),"kind":"raiz","offset":Vector2(0,-150),"period":5.0,"pause":1.0,"phase":0.0}],
		# Tábua podre que esconde o poço da câmara secreta (cede e o druida cai).
		"planks":[Rect2(840,578,90,20)],
		"enemies":[[650,578,"scout"],[1060,578,"scout"],[1350,300,"fly"]],
		"memories":[{"id":"c5_mapa","object":"mapa","pos":Vector2(520,280),"text":"MAPA DO REINO\nAs fronteiras do Reino Verdejante crescem a cada versão do mapa. As da Rede só diminuem."}],
		"lotus":Vector2(1700,506),"portal":false,
		"exits":[
			{"trigger":"left","to":"ecos","spawn":Vector2(1840,506),"facing":-1.0},
			{"trigger":"right","to":"coracao","spawn":Vector2(80,506),"facing":1.0},
			{"trigger":"zone","zone":Rect2(840,690,90,140),"to":"oxalis","spawn":Vector2(885,90),"facing":1.0,"spawn_vy":300.0},
		],
		"map_rect":Rect2(490,110,170,80)
	},
	{
		"id":"oxalis","name":"Câmara da Oxalis","region":4,"width":1280.0,"theme":"camara",
		"ground":[Rect2(-100,590,1380,200)],
		"ceiling":[Rect2(660,0,180,40),Rect2(930,0,180,40)],
		"props":[
			{"rect":Rect2(100,514,180,20),"kind":"raiz","why":"escada de raízes de volta ao poço"},
			{"rect":Rect2(300,438,180,20),"kind":"raiz","why":"escada de raízes"},
			{"rect":Rect2(500,362,180,20),"kind":"raiz","why":"escada de raízes"},
			{"rect":Rect2(700,286,180,20),"kind":"raiz","why":"escada de raízes"},
			{"rect":Rect2(860,210,170,20),"kind":"raiz","why":"salto até a boca do poço"},
		],
		"enemies":[],
		"memories":[],
		# Altar da 5ª flor secreta (GDD §6): a Oxalis Roxa.
		"oxalis":Vector2(1100,590),
		"lotus":null,"portal":false,
		"exits":[{"trigger":"zone","zone":Rect2(840,60,90,100),"to":"raizes","spawn":Vector2(985,570),"facing":1.0,"spawn_vy":-620.0}],
		"map_rect":Rect2(510,200,120,70)
	},
	{
		"id":"coracao","name":"Coração da Rede","region":5,"width":1280.0,"theme":"camara",
		"ground":[Rect2(-100,506,1380,300)],
		"props":[
			{"rect":Rect2(620,430,180,20),"kind":"raiz","why":"a raiz de tudo (memória)"},
		],
		"enemies":[],
		"memories":[{"id":"c5_trono","object":"trono","pos":Vector2(710,430),"text":"A RAIZ DE TUDO\nEla não tem trono. Tem raízes em cada canto do reino. Tudo o que morreu lá em cima, ela guardou aqui embaixo."}],
		"lotus":Vector2(300,506),"portal":true,
		"exits":[{"trigger":"left","to":"raizes","spawn":Vector2(1840,506),"facing":-1.0}],
		"map_rect":Rect2(670,110,120,80)
	},
]

static func room(id: String) -> Dictionary:
	for r in ROOMS:
		if r["id"] == id:
			var out: Dictionary = r.duplicate()
			var branches: Array[Rect2] = []
			for prop in r["props"]:
				branches.append(prop["rect"])
			out["branches"] = branches
			for key in ["ceiling", "movers", "planks", "fruits"]:
				if not out.has(key):
					out[key] = []
			return out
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
