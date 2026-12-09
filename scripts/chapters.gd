extends RefCounted
## Capítulos (fases) jogáveis. Cada um diz qual script de mundo usar e os textos que o Main mostra.
## Para conectar uma fase nova: crie o mundo dela estendendo scripts/world.gd (ver
## scripts/parte3/world_campos.gd), acrescente uma entrada em LIST e o número dela em ORDER.
## A parte 2 (em desenvolvimento) entra como 2, entre 1 e 3, sem mexer nas outras entradas.

const LIST = {
	1: {
		"world": "res://scripts/world.gd",
		"level": "res://scripts/level_data.gd",
		"title": "Parte 1 · Reino Verdejante",
		"start": Vector2(130, 666),   # chegada na Bosque, vinda do santuário
		"trail_region": "REINO VERDEJANTE",
		"trail_subtitle": "TRILHA DO LÓTUS",
		"sanctuary_region": "SANTUÁRIO DO LÓTUS",
		"sanctuary_subtitle": "ONDE O DRUIDA NASCE",
		"arena_region": "NINHO",
		"arena_subtitle": "TATO / PRIMEIRO GUARDIÃO",
		"boss_name": "Azurescens, a Pele Dormente",
		"boss_hp": 300,
		"intro_notice": "ENCONTRE A LUZ  ·  siga à direita e escute as memórias",
		"arena_notice": "AZURESCENS  ·  a Pele Dormente",
		"reward": "flower",
		"victory_title": "O primeiro fragmento",
		"victory_text": "A Calêndula brotou do corpo do Hospedeiro. O tato desperta: a Rede já não manda no seu corpo. Use F para curar a dormência.\n\nA pétala laranja encontra seu lugar no colar. A luz dos olhos vacila. O que ele estava protegendo?",
		"victory_footer": "VOLTE ÀS COPAS  ·  a Rede não te segura mais",
		"victory_sound": "bencao_calendula",
		"retry_label": "Testar a Calêndula · repetir luta",
		# Travessia (scripts/chapter_transition.gd): fala ao deixar a fase.
		"leaving_line": "A Calêndula desperta o tato. A gema laranja pulsa no amuleto, e as raízes abrem caminho para a superfície.",
		"travel_music": "flor",
	},
	3: {
		"world": "res://scripts/parte3/world_campos.gd",
		"level": "res://scripts/parte3/level_campos.gd",
		"title": "Parte 3 · Campos de Cultivo",
		"start": Vector2(130, 490),
		"trail_region": "CELEIRO EM RUÍNAS",
		"trail_subtitle": "CAMPOS DE CULTIVO",
		"arena_region": "EIRA DO CORO",
		"arena_subtitle": "AUDIÇÃO / TERCEIRO GUARDIÃO",
		"boss_name": "Claviceps, o Coro Envenenado",
		"boss_hp": 200,
		"intro_notice": "O CAMPO CANTA  ·  nem todo som diz a verdade; confie no que você vê",
		"arena_notice": "CLAVICEPS  ·  o Coro Envenenado",
		"reward": "lavanda",
		"victory_title": "O terceiro fragmento",
		"victory_text": "Lavanda adquirida. Use Q para ouvir a verdade por 5 s: os avisos voltam ao lado real e uma seta lilás aponta o golpe.\n\nO coro se cala. O pão do celeiro não vai mais envenenar ninguém. Mas quem semeou o esporão?",
		"victory_footer": "PARTE 3 CONCLUÍDA  ·  3 de 5 confrontos",
		"victory_sound": "bencao_lavanda",
		"retry_label": "Testar a Lavanda · repetir luta",
		"leaving_line": "A Lavanda abre os ouvidos. O canto falso do campo se cala atrás do druida.",
		# Falas ao chegar (depois das regiões cobertas de névoa no caminho).
		"arrival_lines": [
			"Ao entardecer, a estrada desce para os campos do reino. O centeio está alto demais, e escuro na ponta.",
			"De longe vem um canto. Ele parece vir da esquerda... ou da direita. Nem todo som diz a verdade.",
		],
		"travel_music": "campos",
	},
	4: {
		"world": "res://scripts/parte4/world_mercado.gd",
		"level": "res://scripts/parte4/level_mercado.gd",
		"title": "Parte 4 · Antigo Mercado",
		"start": Vector2(130, 506),
		# Fases em salas: sala inicial (Main reconstrói o mundo a cada saída de sala).
		"start_room": "portao",
		"trail_region": "PORTÃO DO MERCADO",
		"trail_subtitle": "ANTIGO MERCADO",
		"arena_region": "ÁTRIO DAS IRMÃS",
		"arena_subtitle": "PALADAR E OLFATO / QUARTO CONFRONTO",
		"boss_name": "Phalloides & Pantherina, as Irmãs Amanita",
		"boss_hp": 220,
		"intro_notice": "",
		"arena_notice": "AS IRMÃS AMANITA",
		"reward": "coroa",
		"victory_title": "O quarto fragmento",
		"victory_text": "Coroa-de-Cristo adquirida. Use R para cobrir o druida de espinhos por 4 s: o próximo golpe recebido volta para quem bateu.\n\nO mercado está vazio de novo. Nas bancas, ninguém vende mais cogumelos. Quem começou a vendê-los?",
		"victory_footer": "PARTE 4 CONCLUÍDA  ·  4 de 5 confrontos",
		"victory_sound": "bencao_coroa",
		"victory_color": "e8506a",
		"retry_label": "Testar a Coroa · repetir luta",
		"leaving_line": "Os espinhos da Coroa se fecham em volta do amuleto. Atrás do druida, as bancas vazias rangem ao vento.",
		"arrival_lines": [
			"A estrada dos lavradores termina num portão de pedra. Lá dentro, cheiro de fruta madura, forte demais para um mercado abandonado.",
			"Confie no nariz. Nem tudo o que parece fruto é fruto.",
		],
		"travel_music": "mercado",
	},
	5: {
		"world": "res://scripts/parte5/world_centro.gd",
		"level": "res://scripts/parte5/level_centro.gd",
		"title": "Parte 5 · O Centro",
		"start": Vector2(130, 506),
		"start_room": "borda",
		"trail_region": "BORDA DA RAIZ",
		"trail_subtitle": "O CENTRO",
		"arena_region": "CORAÇÃO DA REDE",
		"arena_subtitle": "SINESTESIA / CONFRONTO FINAL",
		"boss_name": "Amanita, Mãe de Todos os Sonhos",
		"boss_hp": 300,
		"intro_notice": "",
		"arena_notice": "AMANITA",
		# Fase final: não há flor depois do chefe; a luta termina num dos dois finais (GDD §8).
		"reward": "final",
		"victory_title": "",
		"victory_text": "",
		"victory_footer": "",
		"victory_sound": "bencao_oxalis",
		"retry_label": "",
		"leaving_line": "",
		"arrival_lines": [
			"Debaixo do mercado, as raízes descem mais fundo do que qualquer planta já foi. Os fios dourados da Rede brilham no escuro.",
			"Aqui embaixo, o corpo parece grande demais, e os passos se repetem. Confie no peso, não nos olhos.",
		],
		"travel_music": "centro",
	},
}

const ORDER = [1, 3, 4, 5]

static func has(id: int) -> bool:
	return LIST.has(id)

static func data(id: int) -> Dictionary:
	return LIST.get(id, LIST[1])

## Próximo capítulo jogável depois de `id`, ou 0 se não houver.
static func next_after(id: int) -> int:
	var index = ORDER.find(id)
	if index < 0 or index + 1 >= ORDER.size():
		return 0
	return ORDER[index + 1]
