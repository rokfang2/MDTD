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
# Focos de luz: orar aqui faz nascer a lótus (checkpoint). O primeiro fica além de x=1000,
# como na fase 1 (Main considera o início, x<1000, um ponto ainda não aceso).
const LOTUSES = [Vector2(1490,490),Vector2(4100,470),Vector2(5900,506),Vector2(7250,450)]
# [x, y, tipo] ou [x, y, tipo, "corista"]. Coristas são cuspidores cujo aviso SOA do lado
# oposto ao real (a trilha ensina a mentira sonora do chefe); o sinal visual nunca mente.
const ENEMIES = [
	[600,490,"scout"],[1250,490,"scout"],[900,262,"fly"],[1950,506,"spitter"],
	[2450,506,"scout"],[3100,546,"spitter","corista"],[3000,278,"fly"],[3700,506,"scout"],[4050,470,"spitter","corista"],
	[4600,506,"scout"],[5350,578,"scout"],[5100,278,"fly"],[6000,506,"spitter","corista"],[6300,506,"scout"],
	[6750,506,"scout"],[7350,450,"spitter","corista"],[7200,374,"fly"],[7900,506,"scout"],[8250,506,"spitter","corista"]
]
# Chuva de esporão (ensina o padrão de mesmo nome do chefe): marcas no chão, aviso sonoro
# verdadeiro e grãos que caem na superfície mais alta. Ficar sob o passadiço protege.
const RAIN_FIELDS = [
	{"start":2250.0,"end":3860.0,"period":2.8,"count":3},
	{"start":6560.0,"end":8400.0,"period":2.4,"count":4}
]
# Memórias são objetos do cenário (ata 27/10, 2.3), cada um com objeto, texto e pista sonora.
const MEMORIES = [
	{"id":"c3_espantalho","object":"espantalho","pos":Vector2(980,450),"text":"ESPANTALHO DE PALHA\nOs campos cresceram até a beira da floresta antiga. Depois, além dela. O espantalho foi fincado onde antes não havia caminho."},
	{"id":"c3_espiga","object":"espiga","pos":Vector2(3250,546),"text":"ESPIGA ESCURA\nO esporão nasce dentro do grão, no lugar da semente. Quem colheu sem olhar levou o fungo para dentro de casa."},
	{"id":"c3_sino","object":"sino","pos":Vector2(3150,278),"text":"O SINO DO CAMPO\nO sino chamava para a colheita. Na última, tocou sozinho. Os que dançaram até cair juravam ouvir a música vindo do lado errado."},
	{"id":"c3_moinho","object":"moinho","pos":Vector2(5310,202),"text":"PÁS DO MOINHO\nO moinho moeu tudo o que chegou: centeio, palha, esporão. O pão daquele inverno foi repartido com todo o reino."},
	{"id":"c3_saco","object":"saco","pos":Vector2(5340,578),"text":"SACO DE SEMENTES\nSementes guardadas fundo demais, abaixo da raiz mais antiga. A Rede não roubou nada: só fechou o próprio chão."},
	{"id":"c3_pao","object":"pao","pos":Vector2(7500,450),"text":"PÃO COMPARTILHADO\nDisseram que o Coro envenenou o reino. Mas foi o reino que plantou no campo dele, colheu o que ele era e chamou de pão."}
]

static func ground() -> Array[Rect2]:
	return [Rect2(-100,490,900,300), Rect2(800,450,300,340), Rect2(1100,490,600,300), Rect2(1700,506,1172,300),
		# Campo: sulco baixo sob o passadiço e terraço antes do segundo foco de luz.
		Rect2(2872,546,500,260), Rect2(3372,506,500,300), Rect2(3872,470,472,330),
		# Moinho: poço de 72 px com saída pelos dois lados.
		Rect2(4344,506,800,300), Rect2(5144,578,400,260), Rect2(5544,506,972,300),
		# Eira: plataforma de debulha elevada antes do portal.
		Rect2(6516,506,600,300), Rect2(7116,450,500,350), Rect2(7616,506,1072,300)]

static func branches() -> Array[Rect2]:
	return [Rect2(380,414,170,20), Rect2(540,338,180,20), Rect2(700,262,300,20),
		Rect2(2420,430,180,20), Rect2(2600,354,180,20), Rect2(2780,278,620,20), Rect2(3420,354,180,20), Rect2(3600,430,180,20),
		Rect2(4560,430,190,20), Rect2(4760,354,190,20), Rect2(4960,278,520,20), Rect2(5200,202,220,20), Rect2(5500,354,190,20), Rect2(5700,430,190,20),
		Rect2(6700,430,200,20), Rect2(6880,374,600,20), Rect2(7640,430,200,20)]

## Topo da superfície mais alta em x (onde cai um grão de esporão).
static func top_surface(x: float) -> float:
	var top = 2000.0
	for rect in ground() + branches():
		if x >= rect.position.x and x <= rect.end.x:
			top = minf(top, rect.position.y)
	return top
