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
		# Nova fase 1 · sala 2, BOSQUE (docs/fases/parte1_floresta_e_formigueiro.md).
		# O id "entrada" continua, porque saves e o início do capítulo apontam para ele.
		# CENA PINTADA (assets/textures/cena_bosque.png, docs/arte_ia/17_bosque_pintado/):
		# chão, plataformas e a entrada da ruína já estão na imagem; a colisão abaixo
		# foi medida em cima dela. 1 px da imagem = 0,879 do mundo; mundo = px*0,879 - (160, 90).
		# A escada da ruína (x 1589-1853) vai virar a passagem para as Ruínas.
		"id":"entrada","name":"Bosque","region":0,"theme":"garden","width":3280.0,
		"bg":"res://assets/textures/cena_bosque.png","platform_style":"root","painted":true,"bg_top":-102.0,
		"ground":[Rect2(-200,666,756,400),Rect2(710,708,879,400),Rect2(1589,789,264,400),Rect2(1853,726,580,400),Rect2(2609,655,175,400),Rect2(3004,574,476,400)],
		"slopes":[[Vector2(556,666),Vector2(710,708)],[Vector2(1589,708),Vector2(1773,789)],[Vector2(2433,726),Vector2(2609,655)],[Vector2(2784,655),Vector2(3004,574)]],
		"branches":[Rect2(534,570,295,20),Rect2(895,483,307,20),Rect2(1314,405,310,20),Rect2(1725,373,289,20),Rect2(2108,364,290,20),Rect2(2490,473,237,20)],
		"enemies":[[1150,708,"scout"],[2150,726,"scout"],[2150,586,"fly"]],
		"memories":[{"id":"roots","pos":Vector2(1470,405),"text":"SEIVA FOSSILIZADA
As raízes desceram além de onde a luz alcança. Não procuravam água. Procuravam mais terra."}],
		"lotus":null,"portal":false,
		"exits":[{"trigger":"right","to":"arvores","spawn":Vector2(80,574),"facing":1.0},
			{"trigger":"door","zone":Rect2(1700,700,130,110),"to":"ruinas","spawn":Vector2(120,449.6),"facing":1.0,"prompt":"E  ·  descer às Ruínas"}],
		"jumps":{"right":[620.0,1000.0,1400.0],"left":[1820.0]},
		"loops":[{"id":"verde_high","memory":"roots","points":[Vector2(300,666),Vector2(680,570),Vector2(1050,483),Vector2(1470,405),Vector2(1870,373),Vector2(2250,364),Vector2(2600,473),Vector2(3100,574)]}],
		"map_rect":Rect2(0,104,189,104)
	},
	{
		# Nova fase 1 · sala 3, ÁRVORES ALTAS (nome provisório). Cena pintada alta:
		# assets/textures/cena_arvores_altas.png (docs/arte_ia/18_arvores_altas/, montada
		# por montar_limpo.py: fundo limpo + chão padrão + plataformas do Bosque). 1 px = 0,879 do mundo; mundo = (px*0,879 - 160, (py-1226)*0,879 + 574).
		# Embaixo o caminho segue para a direita; a escada de plataformas sobe até a
		# abertura nas copas (Mirante, ainda não existe; o impulso da Rede vai bloquear lá em cima).
		"id":"arvores","name":"Árvores altas","region":0,"theme":"garden","width":2042.5,
		"bg":"res://assets/textures/cena_arvores_altas.png","platform_style":"root","painted":true,"bg_top":-515.5,
		"ground":[Rect2(-200,574,2460,400)],
		"slopes":[],
		"branches":[Rect2(-19,492,307,20),Rect2(402,406,256,20),Rect2(772,320,303,20),Rect2(1189,233,301,20),Rect2(1607,147,297,20),Rect2(1233,61,256,20),Rect2(811,-25,307,20),Rect2(438,-111,256,20),Rect2(807,-197,303,20)],
		"enemies":[[1300,574,"scout"]],
		"memories":[],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"left","to":"entrada","spawn":Vector2(3200,574),"facing":-1.0},
			{"trigger":"right","to":"fronteira","spawn":Vector2(80,653),"facing":1.0},
			{"trigger":"zone","zone":Rect2(800,-420,330,130),"to":"mirante","spawn":Vector2(560,596),"facing":1.0,"spawn_vy":-450.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(193,0,69,207)
	},
	{
		# Nova fase 1 · sala 5, FRONTEIRA. Cena pintada (assets/textures/cena_fronteira.png,
		# docs/arte_ia/19_fronteira/): só chão, sem plataformas. A floresta escurece e os
		# fungos começam; a lótus fica na parte verde, antes dos inimigos mais agressivos.
		# 1 px = 0,879 do mundo; mundo = (px*0,879 - 160, py*0,879 - 90).
		"id":"fronteira","name":"Fronteira","region":1,"theme":"garden","width":3280.0,
		"bg":"res://assets/textures/cena_fronteira.png","platform_style":"root","painted":true,"bg_top":-102.0,
		"ground":[Rect2(-200,653,743,400),Rect2(675,701,2805,400)],
		"slopes":[[Vector2(543,653),Vector2(675,701)]],
		"branches":[],
		"enemies":[[1700,701,"scout"],[2250,701,"scout"],[2800,701,"spitter"],[2250,561,"fly"]],
		"memories":[],
		"lotus":Vector2(420,653),"portal":false,
		"exits":[
			{"trigger":"left","to":"arvores","spawn":Vector2(1960,574),"facing":-1.0},
			{"trigger":"right","to":"alem","spawn":Vector2(80,701),"facing":1.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(267,104,189,104)
	},
	{
		# Nova fase 1 · sala 6, ALÉM (área contaminada). Cena pintada (assets/textures/cena_alem.png,
		# docs/arte_ia/20_alem/). Duas raízes no caminho viram lombadas (slopes); no fim, o chão sobe
		# para o piso de pedra da ENTRADA PRINCIPAL vista de fora: o druida entra pela porta (zona).
		# 1 px = 0,879 do mundo; mundo = (px*0,879 - 160, py*0,879 - 90).
		"id":"alem","name":"Além","region":1,"theme":"garden","width":3280.0,
		"bg":"res://assets/textures/cena_alem.png","platform_style":"root","painted":true,"bg_top":-102.0,
		"ground":[Rect2(-200,701,2571,400),Rect2(2477,644,1003,400)],
		"slopes":[[Vector2(2371,701),Vector2(2477,644)]],
		"branches":[],
		"enemies":[[1300,701,"scout"],[1700,701,"spitter"],[2150,701,"scout"],[1700,561,"fly"]],
		"memories":[],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"left","to":"fronteira","spawn":Vector2(3200,701),"facing":-1.0},
			{"trigger":"zone","zone":Rect2(2956,300,600,400),"to":"entrada_principal","spawn":Vector2(3150,420),"facing":-1.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(460,104,189,104)
	},
	{
		# Nova fase 1 · sala 8, ENTRADA PRINCIPAL do formigueiro. Cena pintada pelo Gemini
		# (assets/textures/cena_entrada_principal.png, docs/arte_ia/21_entrada_principal/).
		# O druida vem do Além pela DIREITA (patamar alto da escadaria), desce ao piso de pedra e
		# entra no Formigueiro pela porta em arco da esquerda. A saída é uma zona que começa na
		# parte preta da porta e vai até a borda, para ele nunca chegar ao fim do cenário (parede).
		# Pisada ~12 px dentro da pedra. 1 px = 0,879 do mundo; mundo = (px*0,879 - 160, py*0,879 - 90).
		# A lótus fica no piso, antes da porta do labirinto. Porta leva ao Formigueiro.
		"id":"entrada_principal","name":"Entrada principal","region":1,"theme":"garden","width":3280.0,
		"bg":"res://assets/textures/cena_entrada_principal.png","platform_style":"root","painted":true,
		"ground":[Rect2(-200,565,530,400),Rect2(540,648,2157,400),Rect2(2986,420,494,400)],
		"slopes":[[Vector2(330,565),Vector2(540,648)],[Vector2(2697,648),Vector2(2986,420)]],
		"branches":[],
		"enemies":[[1300,648,"scout"],[2000,648,"spitter"],[1300,508,"fly"]],
		"memories":[],
		"lotus":Vector2(700,648),"portal":false,
		"exits":[
			{"trigger":"right","to":"alem","spawn":Vector2(2860,644),"facing":-1.0},
			{"trigger":"zone","zone":Rect2(-300,300,465,400),"to":"formigueiro","spawn":Vector2(2270,-278),"facing":-1.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(653,104,189,104)
	},
	{
		# Nova fase 1 · sala 9, FORMIGUEIRO (labirinto). Cena pintada pelo Gemini
		# (assets/textures/cena_formigueiro.png, docs/arte_ia/22_formigueiro/), em escala 1:1:
		# mundo = (px - 160, py - 600) para a colisão; a imagem fica 10 acima (bg_top -610) para o
		# pé afundar na terra batida. Quatro andares de lajes; as rampas são lajes com a ponta
		# inclinada (polígonos em "solids") e descem para o andar de baixo. Entra pela porta de pedra
		# no alto à direita (vindo da Entrada principal) e sai pela pedra no fundo à esquerda (Ninho).
		# Sala escura: só há luz perto do druida, dos cogumelos e da lótus ("dark").
		# Becos: fim do andar 2 (folhas), começo do andar 3 (cogumelos), fim do andar 4. O ovo
		# (andar 1) e a ponta esquerda do andar 2 só se alcançam com dash.
		"id":"formigueiro","name":"Formigueiro","region":1,"theme":"garden","width":2368.0,
		"bg":"res://assets/textures/cena_formigueiro.png","platform_style":"root","painted":true,"bg_top":-610.0,
		"ground":[
			Rect2(-160,-800,2688,400),
			Rect2(-160,-400,490,122), Rect2(-160,-278,1605,40), Rect2(1702,-278,826,40), Rect2(2440,-400,88,122),
			Rect2(-160,-85,395,153), Rect2(2135,-85,393,153),
			Rect2(-160,68,610,40), Rect2(720,68,1808,40),
			Rect2(-160,290,265,122), Rect2(2135,290,393,126),
			Rect2(-160,412,1832,40), Rect2(1900,416,628,40),
			Rect2(1875,640,653,40),
			Rect2(-400,762,2928,338)
		],
		"slopes":[],
		"solids":[
			[Vector2(1480,-88),Vector2(1702,-278),Vector2(1702,-55),Vector2(1480,-55)],
			[Vector2(450,68),Vector2(685,262),Vector2(685,295),Vector2(450,295)],
			[Vector2(1710,600),Vector2(1900,416),Vector2(1900,640),Vector2(1710,640)]
		],
		"branches":[
			# Volta para cima (o pulo alcança ~109 px; as rampas terminam ~155 px acima do andar de baixo).
			# Degraus invisíveis, atravessáveis por baixo, como os tijolinhos das Ruínas.
			Rect2(1600,680,60,16), Rect2(1700,470,60,16),       # fundo -> andar 3 (rampa da direita e o vão)
			Rect2(760,350,70,16), Rect2(695,290,55,16),         # andar 3 -> ponta da rampa da esquerda
			Rect2(480,64,60,16), Rect2(610,64,60,16),          # vão do andar 2 (esquerda <-> direita)
			Rect2(1355,-5,70,16)         # andar 2 -> ponta da rampa de cima
		],
		# Lajes dos andares atravessáveis por baixo, como as plataformas: o teto não corta o pulo.
		"oneway":[Rect2(-160,-278,1605,40), Rect2(1702,-278,826,40), Rect2(-160,68,610,40), Rect2(720,68,1808,40),
			Rect2(-160,412,1832,40), Rect2(1900,416,628,40), Rect2(1875,640,653,40)],
		"dark":{"rect":Rect2(-400,-700,3200,1700),"player_radius":200.0,"light_radius":95.0,"darkness":0.93,
			"lights":[Vector2(-39,-44),Vector2(-7,-355),Vector2(24,-2),Vector2(131,-360),Vector2(154,352),Vector2(432,653),Vector2(464,300),Vector2(669,726),Vector2(817,43),Vector2(885,45),Vector2(1027,669),Vector2(1032,-306),Vector2(1161,367),Vector2(1299,379),Vector2(1311,-298),Vector2(1568,390),Vector2(1767,49),Vector2(1884,734),Vector2(2063,371),Vector2(2217,449),Vector2(2232,176),Vector2(2335,-233),Vector2(2343,322)]},
		"enemies":[[1300,68,"scout"],[800,412,"scout"]],
		"memories":[],
		"lotus":Vector2(330,762),"portal":false,
		"exits":[
			{"trigger":"zone","zone":Rect2(2335,-420,400,200),"to":"entrada_principal","spawn":Vector2(240,565),"facing":1.0},
			{"trigger":"zone","zone":Rect2(-400,600,455,200),"to":"ninho","spawn":Vector2(3130,628),"facing":-1.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(713,212,129,92)
	},
	{
		# Nova fase 1 · MIRANTE (copas). Sobe-se pela abertura no alto das Árvores altas e chega-se
		# saltando de um buraco nas copas, à esquerda. Sem a Calêndula, o impulso da Rede ("rede")
		# empurra o druida para a esquerda; perto demais ele perde o controle do corpo, fala e volta
		# andando sozinho até cair no buraco (volta às Árvores altas). Com a Calêndula ele passa e,
		# ao chegar em "dash_at", ganha o dash (cena no estilo da introdução).
		# Cena pintada (assets/textures/cena_mirante.png, docs/arte_ia/23_mirante/). Pisada ~12 px dentro
		# das folhas; o buraco é a falha nas copas à esquerda; o galho do mirante sobe no fim e termina
		# sobre o vazio (parede invisível na ponta). 1 px = 0,879 do mundo; mundo = (px*0,879 - 160, py*0,879 - 90).
		"id":"mirante","name":"Mirante","region":1,"theme":"garden","width":3280.0,
		"bg":"res://assets/textures/cena_mirante.png","platform_style":"root","painted":true,
		"ground":[Rect2(-200,596,611,400),Rect2(499,596,1890,400),Rect2(2697,545,184,400),Rect2(2881,-600,700,1600)],
		"slopes":[[Vector2(2389,596),Vector2(2697,545)]],
		"branches":[],
		"enemies":[],
		"memories":[],
		"rede":{"wind_from":900.0,"turn_at":1350.0,"text":"Não consigo seguir... meu corpo não me obedece. A Rede está me puxando de volta."},
		"dash_at":2760.0,
		"lotus":Vector2(2200,596),"portal":false,
		"exits":[
			{"trigger":"zone","zone":Rect2(411,660,88,150),"to":"arvores","spawn":Vector2(960,-280),"facing":-1.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(267,0,189,69)
	},
	{
		# Nova fase 1 · RUÍNAS. Cena pintada pelo Gemini e ajustada por docs/arte_ia/25_ruinas/ajustar.py
		# (vãos alargados para só passarem com dash, poço aberto, bordas estendidas para os arcos ficarem
		# ao alcance). 1 px = 0,879 do mundo; mundo = ((px+182)*0,879 - 160, py*0,879 - 304,5) na arte original.
		# Entra pelo arco da esquerda (vindo da escada da ruína no Bosque), desce a escada, passa pelo altar
		# vazio e sobe os degraus. Vão 1 (~277) e vão 2 (~272): pulo não alcança (~214), pulo + dash sim.
		# Quem cai num vão sobe de volta pelos tijolinhos na parede (branches), do lado oposto ao poço (vão 1: volta; vão 2: segue). Entre os vãos, o poço escuro: queda para a fase 2
		# (avança de fase). Depois do vão 2, o arco da direita leva ao Ninho.
		"id":"ruinas","name":"Ruínas","region":0,"theme":"garden","width":2747.4,
		# A Calêndula (1ª flor sagrada) logo depois da saída do Ninho: quem venceu o chefe a acha ao passar o arco.
		"calendula":Vector2(2490,372.3),
		"bg":"res://assets/textures/cena_ruinas.png","platform_style":"root","painted":true,"max_slope":66.0,
		"ground":[
			Rect2(-200,449.6,388.9,600), Rect2(294.4,657.9,487.8,400),
			Rect2(782.2,592.0,83.5,460), Rect2(865.7,517.3,74.7,540), Rect2(940.4,445.3,83.5,610),
			Rect2(1023.9,372.3,155.6,690), Rect2(1179.5,657.9,347.1,400),
			Rect2(1526.6,372.3,290.0,690), Rect2(1926.5,372.3,160.0,690),
			Rect2(2086.5,657.9,341.9,400), Rect2(2428.4,372.3,519.0,690)
		],
		"slopes":[[Vector2(188.9,449.6),Vector2(294.4,657.9)]],
		"branches":[
			Rect2(1179.5,600,40,16), Rect2(1179.5,520,40,16), Rect2(1179.5,445.3,40,16),
			Rect2(2388.4,600,40,16), Rect2(2388.4,520,40,16), Rect2(2388.4,445.3,40,16)
		],
		"enemies":[[560,657.9,"scout"],[1670,232.3,"fly"]],
		"memories":[],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"zone","zone":Rect2(-300,250,350,300),"to":"entrada","spawn":Vector2(1700,789),"facing":-1.0},
			{"trigger":"zone","zone":Rect2(1816.6,560,110,200),"to":"@proxima_fase","spawn":Vector2.ZERO,"facing":1.0},
			{"trigger":"zone","zone":Rect2(2620.6,200,400,250),"to":"ninho","spawn":Vector2(340,628),"facing":1.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(0,212,158,92)
	},
	{
		# Ninho: câmara do chefe (o chefe entra quando chegar a versão do João). Chega-se pela direita,
		# pelo túnel do fundo do Formigueiro; o arco de pedra da esquerda (a mesma construção das Ruínas)
		# leva ao fim das Ruínas. Cena pintada 2048x512 ampliada 2x: chão = faixa de terra batida.
		"id":"ninho","name":"Ninho","region":1,"theme":"garden","width":3280.0,
		"bg":"res://assets/textures/cena_ninho.png","platform_style":"root","painted":true,
		"ground":[Rect2(-200,628,3680,400)],
		"branches":[],
		"enemies":[],
		"memories":[],
		"lotus":null,"portal":false,
		"exits":[
			{"trigger":"right","to":"formigueiro","spawn":Vector2(120,762),"facing":1.0},
			{"trigger":"zone","zone":Rect2(-300,420,560,300),"to":"ruinas","spawn":Vector2(2560,372.3),"facing":-1.0}
		],
		"jumps":{"right":[],"left":[]},
		"loops":[],
		"map_rect":Rect2(345,230,363,74)
	},
	{
		"id":"ponte","name":"Ponte Viva","region":1,"theme":"garden","width":1920.0,
		"bg":"res://assets/textures/fundo_bosque.png","platform_style":"root",
		"ground":[Rect2(-100,506,600,300),Rect2(500,450,400,350),Rect2(900,506,500,300),Rect2(1400,466,300,340),Rect2(1700,506,320,300)],
		"branches":[Rect2(200,430,180,20),Rect2(380,360,180,20),Rect2(560,282,700,20),Rect2(1260,360,190,20),Rect2(1450,430,180,20)],
		"enemies":[[300,506,"scout"],[1100,506,"scout"],[1550,466,"spitter"]],
		"memories":[
			{"id":"border","pos":Vector2(400,506),"text":"REGISTRO DE FRONTEIRA\nEles não nos seguiram até a superfície. Ficaram lá embaixo, protegendo o que já era deles."},
			{"id":"bridge","pos":Vector2(900,282),"text":"A PONTE VIVA\nPor cima, o vento. Por baixo, a seiva. A Rede reconhece os passos em ambos os caminhos."}
		],
		"lotus":Vector2(700,450),"portal":false,
		"exits":[
			{"trigger":"left","to":"formigueiro","spawn":Vector2(120,762),"facing":1.0},
			{"trigger":"right","to":"poco","spawn":Vector2(80,506),"facing":1.0}
		],
		"jumps":{"right":[470.0,1370.0],"left":[1750.0,950.0,470.0]},
		"loops":[{"id":"ponte_viva","memory":"bridge","points":[Vector2(110,506),Vector2(290,430),Vector2(470,360),Vector2(900,282),Vector2(1350,360),Vector2(1500,430),Vector2(1680,466)]}],
		"map_rect":Rect2(415,100,30,90)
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
