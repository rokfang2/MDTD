extends RefCounted

# Primeira fase redesenhada: cada região tem identidade própria, sem repetir
# o padrão antigo ("escada de galhos, trecho reto longo, escada de volta").
# A inspiração é o layout das áreas de Hollow Knight: rotas paralelas que
# se reconectam, um poço vertical, uma sala ampla com ilhas, uma subida pela
# copa e um vestíbulo fechado antes do portal. Só geometria — a arte do
# atlas já desenha qualquer plataforma (chão sólido e galhos de mão única).
# Regras que o desenho respeita: cadeia de chão contínua (degraus <= 90px,
# vãos <= 120px, fundo <= 650), galhos com largura <= 840px, saltos de
# 109px do druida (pulo + corrida, sem dash) nas duas direções.

const WIDTH = 13032.0
const PORTAL_X = WIDTH - 66.0
const PORTAL_Y = 506.0
const REGIONS = [
	{"name":"Reino Verdejante","start":0.0,"end":2172.0},
	{"name":"Travessia de Raízes","start":2172.0,"end":4344.0},
	{"name":"Descida da Rede","start":4344.0,"end":6516.0},
	{"name":"Galerias de Seiva","start":6516.0,"end":8688.0},
	{"name":"Copas Antigas","start":8688.0,"end":10860.0},
	{"name":"Vestíbulo do Ninho","start":10860.0,"end":WIDTH}
]
# Três lótus: o quarto (10580,450) foi removido de propósito — quatro
# checkpoints eram muitos para uma só fase.
const LOTUSES = [Vector2(1490,506),Vector2(5310,506),Vector2(8470,506)]
const ENEMIES = [
	# Ordem histórica preservada: testes e saves anteriores mantêm seus índices.
	[570,490,"scout"],[880,444,"scout"],[1770,506,"scout"],[2500,506,"scout"],
	[2910,450,"spitter"],[3410,506,"scout"],[4000,506,"spitter"],[4700,506,"scout"],
	[6000,650,"spitter"],[3100,282,"fly"],[5200,278,"fly"],
	[6600,506,"scout"],[7200,650,"scout"],[7600,578,"spitter"],
	[8880,506,"scout"],[9300,578,"spitter"],[9750,278,"fly"],[10020,578,"scout"],
	[11030,450,"scout"],[11500,610,"spitter"],[12620,506,"scout"]
]
# Pontos de salto do percurso principal, em ordem de percurso. 25 ticks
# segurando pulo a 60Hz. Saltos à direita sobem os degraus do chão; saltos
# à esquerda são o espelho, para o retorno.
const MAIN_JUMPS = {
	"right":[630.0,990.0,2650.0,3040.0,3430.0,5220.0,6160.0,6320.0,7420.0,8080.0,8340.0,9750.0,10090.0,10800.0,11720.0,12020.0],
	"left":[12440.0,11480.0,11200.0,9470.0,9130.0,7780.0,7060.0,6800.0,5960.0,5680.0,5080.0,4800.0,3970.0,3210.0,1450.0,1180.0]
}
# Cada lista inclui os apoios oeste/leste. Percorrê-la ao contrário testa a
# segunda entrada do laço, sem teleporte entre memória e saída/retorno.
const NEW_ROUTE_LOOPS = [
	{"id":"sap_gallery","memory":"sap","points":[Vector2(6580,506),Vector2(6710,430),Vector2(6890,354),Vector2(7110,278),Vector2(7470,278),Vector2(7580,278),Vector2(8020,354),Vector2(8190,430),Vector2(8430,506)]},
	{"id":"old_canopy","memory":"rings","points":[Vector2(8740,506),Vector2(8890,430),Vector2(9050,354),Vector2(9250,278),Vector2(9500,220),Vector2(9750,278),Vector2(9900,354),Vector2(10070,430),Vector2(10240,506)]},
	{"id":"nest_vestibule","memory":"threshold","points":[Vector2(10900,450),Vector2(11020,374),Vector2(11190,298),Vector2(11410,222),Vector2(11570,222),Vector2(11680,298),Vector2(11850,222),Vector2(12120,298),Vector2(12300,374),Vector2(12440,430),Vector2(12620,506)]}
]
const MEMORIES = [
	{"id": "roots", "pos": Vector2(820, 444), "text": "SEIVA FOSSILIZADA\nAs raízes desceram além de onde a luz alcança. Não procuravam água. Procuravam mais terra."},
	{"id": "border", "pos": Vector2(1900, 506), "text": "REGISTRO DE FRONTEIRA\nEles não nos seguiram até a superfície. Ficaram lá embaixo, protegendo o que já era deles."},
	{"id": "canopy", "pos": Vector2(960, 262), "text": "SOBRE AS COPAS\nA trilha dos sentinelas contorna as raízes. Todos os caminhos voltam à floresta."},
	{"id": "bridge", "pos": Vector2(2700, 360), "text": "A PONTE VIVA\nPor cima, o vento. Por baixo, a seiva. A Rede reconhece os passos em ambos os caminhos."},
	{"id": "echo", "pos": Vector2(5500, 278), "text": "O HOSPEDEIRO\nA formiga ainda caminha. Mas os fios dourados em suas costas escolhem a direção."},
	{"id":"sap","pos":Vector2(7470,278),"text":"GALERIAS DE SEIVA\nAs raízes guardaram a água no fundo. Acima delas, a antiga passagem ainda liga as duas margens."},
	{"id":"rings","pos":Vector2(9500,220),"text":"ANÉIS DAS COPAS\nCada camada cresceu em torno de uma ausência. A floresta lembra o espaço que os antigos deixaram."},
	{"id":"threshold","pos":Vector2(11680,298),"text":"ANTES DO NINHO\nQuem chegou por baixo ouviu a Rede primeiro. Quem voltou por cima aprendeu a distinguir suas vozes."}
]

static func ground() -> Array[Rect2]:
	return [
		# Reino Verdejante: introdução suave — degraus baixos e trechos planos.
		Rect2(-100,490,800,250), Rect2(700,444,340,300), Rect2(1140,466,250,300), Rect2(1390,506,1322,300),
		# Travessia de Raízes: o caminho baixo afunda num desnível (450 -> 506
		# -> 466 -> 506), em paralelo à ponte viva de galhos por cima.
		Rect2(2712,450,340,350), Rect2(3152,506,340,300), Rect2(3492,466,420,340), Rect2(3912,506,432,300),
		# Descida da Rede: poço em degraus até a bacia 650, com um patamar em
		# 506 no meio onde fica o segundo lótus; depois a subida de volta.
		Rect2(4344,506,400,300), Rect2(4744,530,280,300), Rect2(5024,578,260,300), Rect2(5284,506,340,340),
		Rect2(5624,578,280,300), Rect2(5904,650,320,250), Rect2(6224,578,160,300), Rect2(6384,506,132,340),
		# Galerias de Seiva: sala ampla com a bacia 650 partida por uma ilha
		# em 578 no meio — o fundo baixo que a rota principal atravessa.
		Rect2(6516,506,224,340), Rect2(6740,578,260,300), Rect2(7000,650,480,250), Rect2(7480,578,240,300),
		Rect2(7720,650,420,250), Rect2(8140,578,260,300), Rect2(8400,506,288,340),
		# Copas Antigas: o chão afunda numa depressão escura (650) sob a
		# subida da copa — a rota baixa passa por baixo dos galhos.
		Rect2(8688,506,380,340), Rect2(9068,578,340,300), Rect2(9408,650,400,250), Rect2(9808,578,340,300),
		Rect2(10148,506,712,340),
		# Vestíbulo do Ninho: degraus íngremes de 80px até a bacia 610 e a
		# escadaria final de volta a 506, já diante do portal.
		Rect2(10860,450,260,360), Rect2(11120,530,280,340), Rect2(11400,610,400,280), Rect2(11800,530,300,340),
		Rect2(12100,450,280,360), Rect2(12380,506,652,340)]

static func branches() -> Array[Rect2]:
	# Rotas de ida e volta: degraus dos dois lados, sem portas de sentido único.
	return [
		# Reino Verdejante: estrada alta com entrada oeste e entrada leste.
		Rect2(420,414,160,20), Rect2(560,338,160,20), Rect2(690,262,550,20), Rect2(1210,338,170,20), Rect2(1350,414,180,20),
		# Travessia de Raízes: a ponte viva — um só vão alto sobre o desnível.
		Rect2(2412,430,180,20), Rect2(2632,360,180,20), Rect2(2780,282,750,20), Rect2(3430,360,190,20), Rect2(3650,430,180,20),
		# Descida da Rede: o vão alto sobre o poço, com escada de galhos no
		# lado leste para subir de volta (578 -> 506 -> 430).
		Rect2(4500,430,190,20), Rect2(4710,354,190,20), Rect2(4900,278,840,20), Rect2(5600,354,190,20), Rect2(5810,430,190,20),
		Rect2(5960,578,200,20), Rect2(6040,506,200,20),
		# Galerias de Seiva: o caminho alto sobre a bacia, mais um nicho
		# suspenso sobre a água parada (7260,430).
		Rect2(6620,430,220,20), Rect2(6790,354,220,20), Rect2(6960,278,540,20), Rect2(7480,278,480,20), Rect2(7910,354,220,20),
		Rect2(8080,430,230,20), Rect2(7260,430,200,20),
		# Copas Antigas: a subida pela copa, com o pico em 220 no meio.
		Rect2(8780,430,220,20), Rect2(8940,354,220,20), Rect2(9120,278,710,20), Rect2(9380,220,240,20), Rect2(9780,354,230,20),
		Rect2(9950,430,230,20),
		# Vestíbulo do Ninho: escadaria quebrada sobre a bacia — sobe, desce
		# ao meio e sobe de novo até o portal.
		Rect2(10920,374,230,20), Rect2(11090,298,220,20), Rect2(11260,222,350,20), Rect2(11460,298,470,20), Rect2(11730,222,330,20),
		Rect2(12010,298,230,20), Rect2(12180,374,240,20), Rect2(12320,430,240,20)]
