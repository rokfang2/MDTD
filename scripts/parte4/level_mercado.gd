extends RefCounted
## Parte 4 · Antigo Mercado → Phalloides & Pantherina, as Irmãs Amanita (paladar/olfato).
## Cenas conectadas no estilo da fase 1 (salas, scripts/level_data.gd): cada sala tem chão,
## plataformas com tipo (arte própria), inimigos, memórias-objeto, frutos e saídas.
## O que a trilha ensina (GDD §9), antes da arena:
##  - frutos verdadeiros curam; frutos-isca ferem. Os dois parecem iguais à primeira vista:
##    o CHEIRO não mente (fumaça dourada subindo reta = verdadeiro; fumaça lilás em onda = isca),
##    e a fungada ao chegar perto soa doce ou azeda;
##  - no porão de sementes o dash fica FAMINTO: só recarrega acertando um inimigo, como na luta.
## Regras de altura (as mesmas da fase 1 e da parte 3): degraus de chão de até 72 px, escadas de
## plataforma de 76 px, vãos de no máximo 90 px; nas saídas de borda o chão tem a mesma altura
## dos dois lados; o poço do alçapão leva ao porão (chega caindo do teto) e a escada de prateleiras
## leva de volta (chega subindo ao lado da boca do alçapão).

const REGIONS = [
	{"name":"Portão do Mercado","start":0.0,"end":1.0},
	{"name":"Rua das Barracas","start":1.0,"end":2.0},
	{"name":"Porão de Sementes","start":2.0,"end":3.0},
	{"name":"Praça da Balança","start":3.0,"end":4.0},
	{"name":"Galeria dos Toldos","start":4.0,"end":5.0},
	{"name":"Átrio das Irmãs","start":5.0,"end":6.0},
]
const START_ROOM = "portao"
const START = Vector2(130, 506)

const ROOMS = [
	{
		"id":"portao","name":"Portão do Mercado","region":0,"width":1280.0,"theme":"praca",
		"ground":[Rect2(-100,506,700,300),Rect2(600,450,380,350),Rect2(980,506,400,300)],
		"props":[
			{"rect":Rect2(240,430,140,20),"kind":"caixote","why":"degrau para o arco"},
			{"rect":Rect2(380,354,220,20),"kind":"arco","why":"tabela de trocas no alto do portão"},
		],
		"enemies":[[820,450,"scout"]],
		"memories":[{"id":"c4_placa","object":"placa","pos":Vector2(480,354),"text":"TABELA DE TROCAS\nUm cesto de sementes por três frutos. Dois cogumelos brancos por uma semente rara. Alguém riscou a última linha."}],
		"fruits":[{"pos":Vector2(160,506),"real":true}],
		"lotus":null,"portal":false,
		"exits":[{"trigger":"right","to":"barracas","spawn":Vector2(80,506),"facing":1.0}],
		"map_rect":Rect2(0,110,120,80)
	},
	{
		"id":"barracas","name":"Rua das Barracas","region":1,"width":1920.0,"theme":"barracas",
		"ground":[Rect2(-100,506,640,300),Rect2(540,578,300,230),Rect2(930,578,300,230),Rect2(1230,506,300,300),Rect2(1530,506,490,300)],
		"props":[
			{"rect":Rect2(200,430,160,20),"kind":"toldo","why":"rota alta sobre o batedor"},
			{"rect":Rect2(600,502,100,20),"kind":"caixote","why":"fruto-isca em cima do caixote"},
			{"rect":Rect2(700,426,160,20),"kind":"toldo","why":"subida para a passarela de toldos"},
			{"rect":Rect2(880,350,240,20),"kind":"toldo","why":"atravessa o alçapão pelo alto: cesto (memória)"},
			{"rect":Rect2(1150,426,140,20),"kind":"toldo","why":"desce para o foco de luz"},
		],
		"enemies":[[300,506,"scout"],[690,578,"spitter"],[1100,578,"scout"],[1760,506,"spitter"]],
		"memories":[{"id":"c4_cesto","object":"cesto","pos":Vector2(1010,350),"text":"CESTO DE FRUTOS\nOs frutos daqui nunca apodreciam. Diziam que a Rede, por baixo da praça, os mantinha frescos, de graça."}],
		"fruits":[{"pos":Vector2(640,502),"real":false},{"pos":Vector2(1640,506),"real":true},{"pos":Vector2(1700,506),"real":false}],
		"lotus":Vector2(1300,506),"portal":false,
		"exits":[
			{"trigger":"left","to":"portao","spawn":Vector2(1200,506),"facing":-1.0},
			{"trigger":"right","to":"praca","spawn":Vector2(80,506),"facing":1.0},
			# Alçapão: o druida cai ~110 px dentro do poço antes de descer ao porão.
			{"trigger":"zone","zone":Rect2(840,690,90,140),"to":"porao","spawn":Vector2(885,90),"facing":1.0,"spawn_vy":300.0},
		],
		"map_rect":Rect2(130,110,170,80)
	},
	{
		"id":"porao","name":"Porão de Sementes","region":2,"width":1280.0,"theme":"porao","hunger":true,
		"ground":[Rect2(-100,590,1380,200)],
		# Boca do alçapão no teto (sólida como chão; o druida cai pelo vão de 840 a 930).
		"ceiling":[Rect2(660,0,180,40),Rect2(930,0,180,40)],
		"props":[
			{"rect":Rect2(100,514,180,20),"kind":"prateleira","why":"escada de prateleiras de volta ao alçapão"},
			{"rect":Rect2(300,438,180,20),"kind":"prateleira","why":"escada de prateleiras"},
			{"rect":Rect2(500,362,180,20),"kind":"prateleira","why":"escada de prateleiras"},
			{"rect":Rect2(700,286,180,20),"kind":"prateleira","why":"escada de prateleiras"},
			{"rect":Rect2(860,210,170,20),"kind":"prateleira","why":"salto até a boca do alçapão"},
		],
		"enemies":[[420,590,"scout"],[1000,590,"scout"],[600,330,"fly"]],
		"memories":[{"id":"c4_semente","object":"semente","pos":Vector2(1150,590),"text":"SEMENTES ANTIGAS\nGuardadas no porão para a próxima estação. A próxima estação nunca veio: o mercado fechou numa noite só."}],
		"fruits":[{"pos":Vector2(220,590),"real":true},{"pos":Vector2(560,590),"real":false},{"pos":Vector2(1220,590),"real":true}],
		"lotus":null,"portal":false,
		"exits":[{"trigger":"zone","zone":Rect2(840,60,90,100),"to":"barracas","spawn":Vector2(985,570),"facing":1.0,"spawn_vy":-620.0}],
		"map_rect":Rect2(150,200,120,70)
	},
	{
		"id":"praca","name":"Praça da Balança","region":3,"width":1920.0,"theme":"praca",
		"ground":[Rect2(-100,506,500,300),Rect2(400,450,400,350),Rect2(800,506,400,300),Rect2(1200,450,400,350),Rect2(1600,506,420,300)],
		"props":[
			{"rect":Rect2(880,214,160,20),"kind":"balanca","why":"travessão da balança: memória"},
		],
		# Pratos da balança: sobem e descem em oposição (um desce quando o outro sobe).
		"movers":[
			{"rect":Rect2(700,430,120,20),"kind":"prato","offset":Vector2(0,-140),"period":5.0,"pause":0.8,"phase":0.0},
			{"rect":Rect2(1100,430,120,20),"kind":"prato","offset":Vector2(0,-140),"period":5.0,"pause":0.8,"phase":2.5},
		],
		"enemies":[[560,450,"scout"],[1400,450,"scout"],[1760,506,"spitter"]],
		"memories":[{"id":"c4_balanca","object":"balanca","pos":Vector2(960,214),"text":"A BALANÇA\nUm prato para o que se dá, outro para o que se leva. Nos últimos dias, as plantas só usavam um dos pratos."}],
		"fruits":[{"pos":Vector2(260,506),"real":true},{"pos":Vector2(1300,450),"real":false},{"pos":Vector2(1000,506),"real":false}],
		"lotus":Vector2(150,506),"portal":false,
		"exits":[
			{"trigger":"left","to":"barracas","spawn":Vector2(1840,506),"facing":-1.0},
			{"trigger":"right","to":"galeria","spawn":Vector2(80,506),"facing":1.0},
		],
		"map_rect":Rect2(310,110,170,80)
	},
	{
		"id":"galeria","name":"Galeria dos Toldos","region":4,"width":1920.0,"theme":"barracas",
		"ground":[Rect2(-100,506,400,300),Rect2(300,578,300,230),Rect2(600,650,700,170),Rect2(1300,578,300,230),Rect2(1600,506,420,300)],
		"props":[
			{"rect":Rect2(250,430,160,20),"kind":"toldo","why":"rota alta sobre o fosso de frutos podres"},
			{"rect":Rect2(450,354,180,20),"kind":"toldo","why":"rota alta"},
			{"rect":Rect2(660,278,300,20),"kind":"arco","why":"fruto-isca no alto, sobre o vão"},
			{"rect":Rect2(1300,354,160,20),"kind":"toldo","why":"desce para a saída"},
			{"rect":Rect2(1470,430,160,20),"kind":"toldo","why":"desce para a saída"},
		],
		# Tábuas de barraca desabada: cedem 0,55 s depois de pisadas e voltam em 3 s.
		"planks":[Rect2(980,278,100,20),Rect2(1110,278,100,20)],
		"enemies":[[420,578,"scout"],[880,650,"scout"],[1100,650,"spitter"],[820,200,"fly"]],
		"memories":[{"id":"c4_jarro","object":"jarro","pos":Vector2(960,650),"text":"JARRO QUEBRADO\nCaldo de cogumelo branco, a iguaria mais cara da feira. Quem provou dizia que tinha gosto de fruta."}],
		"fruits":[{"pos":Vector2(800,278),"real":false},{"pos":Vector2(1200,650),"real":true},{"pos":Vector2(700,650),"real":false}],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"left","to":"praca","spawn":Vector2(1840,506),"facing":-1.0},
			{"trigger":"right","to":"atrio","spawn":Vector2(80,506),"facing":1.0},
		],
		"map_rect":Rect2(490,110,170,90)
	},
	{
		"id":"atrio","name":"Átrio das Irmãs","region":5,"width":1280.0,"theme":"praca",
		"ground":[Rect2(-100,506,1380,300)],
		"props":[
			{"rect":Rect2(620,430,180,20),"kind":"balcao","why":"balcão vazio: moeda-semente (memória)"},
		],
		"enemies":[],
		"memories":[{"id":"c4_moeda","object":"moeda","pos":Vector2(710,430),"text":"MOEDA-SEMENTE\nDe um lado, uma folha. Do outro, um chapéu de cogumelo, raspado até quase sumir."}],
		"fruits":[{"pos":Vector2(980,506),"real":true},{"pos":Vector2(1040,506),"real":false}],
		"lotus":Vector2(300,506),"portal":true,
		"exits":[{"trigger":"left","to":"galeria","spawn":Vector2(1840,506),"facing":-1.0}],
		"map_rect":Rect2(670,110,120,80)
	},
]

## Sala pronta para o mundo: "branches" (colisão de mão única) vem das plantas tipadas.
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
