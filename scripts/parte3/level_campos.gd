extends RefCounted
## Parte 3 — Campos de Cultivo, trilha até Claviceps, o Coro Envenenado (audição).
## Mesmo contrato de scripts/level_data.gd: World, terreno, solo, mapa e áudio leem estes nomes.
## Regras de altura iguais às da fase 1: galhos a cada 76 px, subidas de chão até 72 px.

const WIDTH = 8688.0
const PORTAL_X = WIDTH - 66.0
const PORTAL_Y = 506.0
const START = Vector2(130, 490)
const REGIONS = [
	{"name":"Celeiro em Ruínas","start":0.0,"end":2172.0},
	{"name":"Campo de Centeio","start":2172.0,"end":4344.0},
	{"name":"Moinho Silencioso","start":4344.0,"end":6516.0},
	{"name":"Eira do Coro","start":6516.0,"end":WIDTH}
]
# Focos de luz: orar aqui faz nascer a lótus (checkpoint). Todos além de x=1000 (Main trata
# o início como ponto ainda não aceso). Cada um fica num lugar calmo, longe de inimigos.
const LOTUSES = [Vector2(1380,522),Vector2(3950,490),Vector2(5950,450),Vector2(7250,450)]
# [x, y, tipo] ou [x, y, tipo, "corista"]. Coristas são cuspidores cujo aviso tem um ECO do
# lado oposto (a trilha ensina a mentira sonora do chefe); o brilho sobre eles nunca mente.
const ENEMIES = [
	[600,490,"scout"],[850,240,"fly"],[1000,450,"scout"],[1700,490,"scout"],[2080,490,"spitter"],
	[2450,506,"scout"],[2600,506,"spitter","corista"],[2850,500,"fly"],[2880,578,"scout"],[3400,506,"spitter","corista"],
	[3150,160,"fly"],[3650,450,"scout"],
	[4500,506,"scout"],[4750,506,"spitter","corista"],[5000,578,"scout"],[5150,578,"scout"],[5450,506,"spitter","corista"],[5850,150,"fly"],[6350,506,"spitter"],
	[6800,506,"spitter","corista"],[7300,330,"fly"],[7700,522,"scout"],[8000,506,"scout"],[8250,506,"spitter","corista"],[8450,506,"scout"]
]
# Chuva de esporão (ensina o padrão de mesmo nome do chefe): marcas no chão, aviso sonoro
# verdadeiro e grãos que param na primeira superfície. Passarelas e abrigos de palha protegem.
const RAIN_FIELDS = [
	{"start":2250.0,"end":3860.0,"period":2.8,"count":3},
	{"start":6560.0,"end":8400.0,"period":2.4,"count":4}
]
# Memórias são objetos do cenário (ata 27/10, 2.3), cada um com objeto, texto e pista sonora.
const MEMORIES = [
	{"id":"c3_espantalho","object":"espantalho","pos":Vector2(1080,300),"text":"ESPANTALHO NO PALHEIRO\nOs campos cresceram até a beira da floresta antiga. Depois, além dela. O espantalho foi fincado onde antes não havia caminho."},
	{"id":"c3_espiga","object":"espiga","pos":Vector2(2850,578),"text":"ESPIGA ESCURA\nO esporão nasce dentro do grão, no lugar da semente. Quem colheu sem olhar levou o fungo para dentro de casa."},
	{"id":"c3_sino","object":"sino","pos":Vector2(3250,202),"text":"O SINO DO CAMPO\nO sino chamava para a colheita. Na última, tocou sozinho. Os que dançaram até cair juravam ouvir a música vindo do lado errado."},
	{"id":"c3_moinho","object":"moinho","pos":Vector2(5780,202),"text":"PÁS DO MOINHO\nO moinho moeu tudo o que chegou: centeio, palha, esporão. O pão daquele inverno foi repartido com todo o reino."},
	{"id":"c3_saco","object":"saco","pos":Vector2(5100,578),"text":"SACO DE SEMENTES\nSementes guardadas fundo demais, abaixo da raiz mais antiga. A Rede não roubou nada: só fechou o próprio chão."},
	{"id":"c3_pao","object":"pao","pos":Vector2(7735,380),"text":"PÃO COMPARTILHADO\nDisseram que o Coro envenenou o reino. Mas foi o reino que plantou no campo dele, colheu o que ele era e chamou de pão."}
]

# Chão por região (topo, largura). Cada região tem um material e um desnível com função:
# poço de debulha com o 1º foco de luz, vala de irrigação com a espiga, poço do moinho com o saco.
static func ground() -> Array[Rect2]:
	var rows = [
		# Celeiro em Ruínas: entrada, assoalho elevado, poço de debulha (foco de luz) e pátio.
		[-100,490,800], [700,450,450], [1150,522,450], [1600,490,572],
		# Campo de Centeio: lavoura, vala de irrigação, lavoura, monte e borda do campo.
		[2172,506,528], [2700,578,300], [3000,506,500], [3500,450,300], [3800,490,544],
		# Moinho Silencioso: pátio, poço do moinho, base, terraço (foco de luz) e saída.
		[4344,506,556], [4900,578,400], [5300,506,400], [5700,450,400], [6100,506,416],
		# Eira do Coro: entrada, eira de pedra elevada (foco de luz), forno e caminho ao portal.
		[6516,506,484], [7000,450,500], [7500,522,400], [7900,506,788]]
	var result: Array[Rect2] = []
	for row in rows:
		result.append(Rect2(row[0], row[1], row[2], 820 - row[1]))
	return result

# Plataformas fixas com tipo (arte própria) e função. Topo = superfície; colisão de mão única.
const PROPS = [
	# Celeiro: fardos empilhados sobem ao palheiro, onde está o espantalho (rota alta sobre o batedor).
	{"rect":Rect2(360,430,100,20),"kind":"fardo","why":"degrau para o palheiro"},
	{"rect":Rect2(440,370,100,20),"kind":"fardo","why":"degrau para o palheiro"},
	{"rect":Rect2(560,300,600,20),"kind":"viga","why":"palheiro: memória do espantalho, foge do batedor"},
	# Pátio: a carroça é abrigo contra o cuspe do cuspidor (o tiro passa abaixo).
	{"rect":Rect2(1820,440,150,20),"kind":"carroca","why":"abrigo do cuspidor"},
	# Campo: cerca e passarela coberta (abrigo da chuva e rota sobre o corista).
	{"rect":Rect2(2260,440,110,20),"kind":"cerca","why":"degrau para a passarela"},
	{"rect":Rect2(2400,370,320,20),"kind":"passarela","why":"abrigo da chuva e rota alta"},
	# Torre do sino: zigue-zague até o sino (memória) acima da chuva.
	{"rect":Rect2(3060,430,110,20),"kind":"torre","why":"subida ao sino"},
	{"rect":Rect2(3180,354,110,20),"kind":"torre","why":"subida ao sino"},
	{"rect":Rect2(3060,278,110,20),"kind":"torre","why":"subida ao sino"},
	{"rect":Rect2(3170,202,170,20),"kind":"sino","why":"memória do sino"},
	# Monte: abrigo de palha (a chuva não passa) antes da borda do campo.
	{"rect":Rect2(3600,370,200,20),"kind":"abrigo","why":"abrigo da chuva"},
	# Moinho: cerca, escada de andaime até o elevador de grãos e o topo (memória das pás).
	{"rect":Rect2(4450,440,110,20),"kind":"cerca","why":"mirante sobre o pátio"},
	{"rect":Rect2(5330,430,110,20),"kind":"andaime","why":"subida ao elevador"},
	{"rect":Rect2(5450,354,110,20),"kind":"andaime","why":"embarque do elevador"},
	{"rect":Rect2(5700,202,300,20),"kind":"andaime","why":"topo do moinho: memória das pás"},
	{"rect":Rect2(6250,446,100,20),"kind":"fardo","why":"salta o cuspidor da saída"},
	# Eira: passarela e abrigo contra a chuva; fardo e forno levam ao pão (memória).
	{"rect":Rect2(6600,430,180,20),"kind":"passarela","why":"degrau para o abrigo"},
	{"rect":Rect2(6820,374,240,20),"kind":"abrigo","why":"abrigo da chuva"},
	{"rect":Rect2(7560,450,100,20),"kind":"fardo","why":"degrau para o forno"},
	{"rect":Rect2(7660,380,150,20),"kind":"forno","why":"memória do pão"},
	{"rect":Rect2(8050,430,220,20),"kind":"abrigo","why":"último abrigo antes da eira"},
]

# Tábuas podres: cedem 0,55 s depois de pisadas e voltam em 3 s. Cruzam poços pelo alto.
const PLANKS = [
	Rect2(1180,450,100,20), Rect2(1320,450,100,20), Rect2(1460,450,100,20),
	Rect2(4930,506,100,20), Rect2(5070,506,100,20), Rect2(5190,506,100,20),
]

# Plataformas móveis (vai e volta, com pausa nas pontas): carroça de feno sobre a vala e o
# elevador de grãos do moinho (único caminho até o topo, onde está a memória das pás).
const MOVERS = [
	{"rect":Rect2(2690,470,120,20),"kind":"carroca_movel","offset":Vector2(200,0),"period":4.5,"pause":0.7},
	{"rect":Rect2(5580,354,110,20),"kind":"elevador","offset":Vector2(0,-152),"period":5.0,"pause":1.0},
]

static func branches() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for prop in PROPS:
		result.append(prop.rect)
	return result

## Topo da superfície mais alta em x (onde cai um grão de esporão).
static func top_surface(x: float) -> float:
	var top = 2000.0
	for rect in ground() + branches():
		if x >= rect.position.x and x <= rect.end.x:
			top = minf(top, rect.position.y)
	return top
