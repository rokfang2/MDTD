extends RefCounted

## Santuário do Lótus: onde o druida nasce.
## Área inicial segura, anterior à primeira fase. O druida surge da lótus
## dourada no centro, cercado pelas plantas que oraram por ele; andar para
## a direita e interagir na luz da saída leva direto à trilha (fase 1).
## A cidade inicial entra aqui depois, entre o santuário e a trilha.
## As falas das plantas não revelam a verdade da Rede (ver GDD §2.2): para
## elas, os fungos são a praga e a lótus é a última esperança.
## Aparência (variant): 0 = invocadora de cabelo comprido com flor branca,
## 1 = invocador robusto de juba de folhas — inspirados na referência Sadida
## do usuário, com desenho próprio. Os da esquerda olham para a direita e os
## da direita olham para a esquerda, todos para a lótus do centro.
## Cor das folhas (tint): 0 = verde original, 1 = laranja, 2 = roxo — só
## algumas plantas variam, para ter mais variedade no santuário.

# Fundo panorâmico (2880x720, no padrão dos fundos da fase 1). As posições x
# abaixo são em pixels dessa imagem; world.gd converte para o mundo (_sx), que
# fica ampliado pelo zoom da câmera. A linha do chão da imagem vira o y 590.
const BACKDROP = "res://assets/textures/fundo_santuario.png"
const IMG_WIDTH = 2880.0
const IMG_GROUND_Y = 640.0    # onde os pés pisam na imagem (na grama, logo à frente da escada)
const SPAWN = Vector2(1525, 590)        # pé da escada, no centro das colunas
const LOTUS_POS = Vector2(1525, 590)
const EXIT_X = 2760.0
const RIGHT_X = 2855.0                  # o druida não passa daqui para a direita
const GROUND = Rect2(-50, 590, 2980, 200)
# O fundo é erguido um pouco para a base da imagem não competir com o chão
# visível: as escadas da imagem passam a ficar atrás dos personagens e o
# chão desenhado (y 590) vira o piso onde eles pisam.
const BACKDROP_LIFT = 0.0

# Teste: altura dos oradores ajoelhados na tela.
const NPC_HEIGHT = 120.0
# Margem do lago: o druida não passa daqui para a esquerda.
const LAKE_EDGE_X = 930.0
const LAKE_LINE = "Águas tão puras quanto a alma que ecoa na floresta."

const NPCS = [
	{"art": 1, "x": 1218.0, "flip": false, "variant": 0, "tint": 0, "line": "Quando sair daqui, siga para a direita. A luz lembra o caminho."},
	{"art": 2, "x": 1333.0, "flip": false, "variant": 1, "tint": 1, "line": "A luz não nos deixou. Ela só estava esperando você nascer."},
	{"art": 3, "x": 1723.0, "flip": true, "variant": 0, "tint": 2, "line": "Oramos tanto que a lótus abriu os olhos."},
	{"art": 4, "x": 1832.0, "flip": true, "variant": 1, "tint": 0, "line": "Leve uma pétala. É pouco, mas é tudo o que nos resta."},
]
