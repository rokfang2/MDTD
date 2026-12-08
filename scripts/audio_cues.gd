extends RefCounted
## Catálogo de áudio (ata 27/10/2026, 4.1). Lista por cenário e função: docs/AUDIO_MAP.md.
## Cada cue lista variações sorteadas sem repetir, bus, volume base (dB), variação de pitch (±) e
## intervalo mínimo entre repetições (s). Avisos de ataque informam o instante do clímax: o diretor
## desloca a reprodução para o clímax coincidir com o golpe, seja qual for a duração do aviso.

const ROOT = "res://assets/audio/"
const TELL_CLIMAX = 1.36
const AVISO_CLIMAX = 0.62

const CUES = {
	# Protagonista ------------------------------------------------------------------
	"passo_musgo": {"files": ["sfx/passo_grama_01.wav", "sfx/passo_grama_02.wav", "sfx/passo_grama_03.wav", "sfx/passo_grama_04.wav"], "db": -12.0, "pitch": 0.06, "gap": 0.08},
	"passo_terra": {"files": ["sfx/passo_terra_raiz_01.wav", "sfx/passo_terra_raiz_02.wav", "sfx/passo_terra_raiz_03.wav"], "db": -12.0, "pitch": 0.06, "gap": 0.08},
	"passo_umido": {"files": ["sfx/passo_umido_01.wav", "sfx/passo_umido_02.wav", "sfx/passo_umido_03.wav", "sfx/passo_umido_04.wav"], "db": -11.0, "pitch": 0.07, "gap": 0.08},
	"passo_madeira": {"files": ["sfx/passo_madeira_01.wav", "sfx/passo_madeira_02.wav", "sfx/passo_madeira_03.wav"], "db": -12.0, "pitch": 0.06, "gap": 0.08},
	"pulo": {"files": ["sfx/pulo.wav"], "db": -11.0, "pitch": 0.05, "gap": 0.05},
	"aterrissagem": {"files": ["sfx/aterrissagem.wav"], "db": -8.0, "pitch": 0.05, "gap": 0.1},
	"aterrissagem_umida": {"files": ["sfx/aterrissagem_umida.wav"], "db": -8.0, "pitch": 0.05, "gap": 0.1},
	"dash": {"files": ["sfx/dash.wav"], "db": -6.0, "pitch": 0.04},
	"dash_bloqueado": {"files": ["sfx/dash_bloqueado_dormencia.wav"], "db": -6.0, "pitch": 0.03, "gap": 0.25},
	"espinho_brota": {"files": ["sfx/espinho_brota.wav"], "db": -15.0, "pitch": 0.05},
	"ataque_espinho": {"files": ["sfx/ataque_espinho_01.wav", "sfx/ataque_espinho_02.wav", "sfx/ataque_espinho_03.wav"], "db": -6.0, "pitch": 0.04},
	"golpe_acerta": {"files": ["sfx/hit_inimigo_01.wav", "sfx/hit_inimigo_02.wav", "sfx/hit_inimigo_03.wav"], "db": -4.0, "pitch": 0.05},
	"golpe_pesado": {"files": ["sfx/hit_pesado.wav"], "db": -3.0, "pitch": 0.05},
	"druida_dano": {"files": ["sfx/druida_dano_01.wav", "sfx/druida_dano_02.wav"], "db": -4.0, "pitch": 0.04},
	"druida_morte": {"files": ["sfx/druida_morte.wav"], "db": -2.0},
	"dormencia_inicio": {"files": ["sfx/dormencia_inicio.wav"], "db": -8.0, "gap": 0.4},
	"controles_invertidos": {"files": ["sfx/controles_invertidos.wav"], "db": -6.0},
	"pulso_evitado": {"files": ["sfx/pulso_evitado.wav"], "db": -8.0},
	"calendula_cura": {"files": ["sfx/calendula_cura.wav"], "db": -6.0},
	"esporo_impacto": {"files": ["sfx/esporo_impacto.wav"], "db": -6.0, "pitch": 0.05},
	# Inimigos da trilha (avisos no bus Telegraph, sempre audíveis) --------------------
	"formiga_aviso": {"files": ["sfx/formiga_aviso.wav"], "bus": "Telegraph", "db": -7.0, "climax": AVISO_CLIMAX},
	"formiga_ataque": {"files": ["sfx/formiga_ataque_melee.wav"], "db": -6.0, "pitch": 0.05},
	"cuspidor_aviso": {"files": ["sfx/cuspidor_aviso.wav"], "bus": "Telegraph", "db": -7.0, "climax": AVISO_CLIMAX},
	"cuspidor_disparo": {"files": ["sfx/formiga_tiro_esporo.wav"], "db": -6.0, "pitch": 0.05},
	"mosca_aviso": {"files": ["sfx/mosca_aviso.wav"], "bus": "Telegraph", "db": -8.0, "climax": AVISO_CLIMAX},
	"mosca_mergulho": {"files": ["sfx/formiga_mergulho_aereo.wav"], "db": -6.0, "pitch": 0.05},
	"formiga_dano": {"files": ["sfx/formiga_dano.wav"], "db": -8.0, "pitch": 0.06},
	"formiga_morte": {"files": ["sfx/formiga_morte.wav"], "db": -6.0, "pitch": 0.04},
	# Cordyceps (tato) -----------------------------------------------------------------
	"cordyceps_rugido": {"files": ["sfx/cordyceps_rugido.wav"], "db": -4.0},
	"tell_raizes": {"files": ["sfx/tell_raizes.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"tell_esporos": {"files": ["sfx/tell_esporos.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"tell_pulso": {"files": ["sfx/tell_pulso.wav"], "bus": "Telegraph", "db": -3.0, "climax": TELL_CLIMAX},
	"tell_mandibulas": {"files": ["sfx/tell_mandibulas.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"raizes_irrompem": {"files": ["sfx/raizes_irrompem.wav"], "db": -3.0, "pitch": 0.03},
	"esporos_lancados": {"files": ["sfx/esporos_lancados.wav"], "db": -5.0, "pitch": 0.03},
	"pulso_inversao": {"files": ["sfx/pulso_inversao.wav"], "db": -4.0},
	"investida_mandibulas": {"files": ["sfx/investida_mandibulas.wav"], "db": -3.0, "pitch": 0.03},
	"cordyceps_dor": {"files": ["sfx/cordyceps_dor.wav"], "db": -7.0, "pitch": 0.06, "gap": 0.6},
	"fase_dois": {"files": ["sfx/fase_dois.wav"], "bus": "Telegraph", "db": -3.0},
	"chefe_colapso": {"files": ["sfx/chefe_colapso.wav"], "db": -2.0},
	"colapso_estalo": {"files": ["sfx/colapso_estalo_01.wav", "sfx/colapso_estalo_02.wav", "sfx/colapso_estalo_03.wav"], "db": -5.0, "pitch": 0.04},
	"chefe_silencia": {"files": ["sfx/chefe_silencia.wav"], "bus": "Music", "db": -4.0},
	# Flores sagradas, lótus e memórias -----------------------------------------------
	"flor_surge": {"files": ["sfx/flor_sagrada_coletada.wav"], "db": -6.0},
	"bencao_calendula": {"files": ["sfx/bencao_calendula.wav"], "bus": "Music", "db": -3.0},
	"lotus_plantar": {"files": ["sfx/lotus_plantar.wav"], "db": -6.0, "pitch": 0.03},
	"lotus_interrompida": {"files": ["sfx/lotus_interrompida.wav"], "db": -8.0},
	"lotus_salvo": {"files": ["sfx/lotus_checkpoint_ativado.wav"], "db": -4.0},
	"lotus_reafirmado": {"files": ["sfx/lotus_reafirmado.wav"], "db": -7.0},
	"lotus_renascimento": {"files": ["sfx/lotus_renascimento.wav"], "db": -5.0},
	"memoria_revelada": {"files": ["sfx/memoria_revelada.wav"], "db": -6.0},
	# Parte 3 · Campos de Cultivo / Claviceps (audição) ----------------------------------
	# O Claviceps só mente na DIREÇÃO do aviso (posição, fase II); o clímax sempre cai no golpe.
	"passo_palha": {"files": ["sfx/passo_palha_01.wav", "sfx/passo_palha_02.wav", "sfx/passo_palha_03.wav"], "db": -12.0, "pitch": 0.07, "gap": 0.08},
	"tell_coro": {"files": ["sfx/tell_coro.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"tell_chuva": {"files": ["sfx/tell_chuva.wav"], "bus": "Telegraph", "db": -3.0, "climax": TELL_CLIMAX},
	"tell_ceifa": {"files": ["sfx/tell_ceifa.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"tell_grande_coro": {"files": ["sfx/tell_grande_coro.wav"], "bus": "Telegraph", "db": -5.0, "climax": 1.8},
	# Eco falso do coro (bus SFX, nunca Telegraph): canta do lado espelhado no instante do golpe.
	"coro_eco": {"files": ["sfx/coro_eco.wav"], "db": -3.0, "climax": TELL_CLIMAX},
	"coro_onda": {"files": ["sfx/coro_onda.wav"], "db": -3.0, "pitch": 0.03},
	"esporao_chuva": {"files": ["sfx/esporao_chuva.wav"], "db": -5.0, "pitch": 0.04},
	"ceifa_corte": {"files": ["sfx/ceifa_corte.wav"], "db": -4.0, "pitch": 0.03},
	"claviceps_pouso": {"files": ["sfx/claviceps_pouso.wav"], "db": -3.0, "pitch": 0.03},
	"grande_coro_explode": {"files": ["sfx/grande_coro_explode.wav"], "db": -2.0},
	"claviceps_rugido": {"files": ["sfx/claviceps_rugido.wav"], "db": -4.0},
	"claviceps_dor": {"files": ["sfx/claviceps_dor.wav"], "db": -7.0, "pitch": 0.06, "gap": 0.6},
	"esporao_impacto": {"files": ["sfx/esporao_impacto.wav"], "db": -6.0, "pitch": 0.05},
	"lavanda_revela": {"files": ["sfx/lavanda_revela.wav"], "db": -6.0},
	"bencao_lavanda": {"files": ["sfx/bencao_lavanda.wav"], "bus": "Music", "db": -3.0},
	# Parte 4 · Antigo Mercado / Irmãs Amanita (paladar e olfato) ---------------------
	"passo_pedra": {"files": ["sfx/passo_pedra_01.wav", "sfx/passo_pedra_02.wav", "sfx/passo_pedra_03.wav"], "db": -12.0, "pitch": 0.06, "gap": 0.08},
	# Fungadas: pista sonora honesta dos frutos (doce = verdadeiro, azeda = isca).
	"fungada_doce": {"files": ["sfx/fungada_doce.wav"], "db": -8.0, "pitch": 0.04, "gap": 0.3},
	"fungada_azeda": {"files": ["sfx/fungada_azeda.wav"], "db": -8.0, "pitch": 0.04, "gap": 0.3},
	"tell_bote": {"files": ["sfx/tell_bote.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"tell_isca": {"files": ["sfx/tell_isca.wav"], "bus": "Telegraph", "db": -3.0, "climax": TELL_CLIMAX},
	"tell_verrugas": {"files": ["sfx/tell_verrugas.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"tell_nuvem": {"files": ["sfx/tell_nuvem.wav"], "bus": "Telegraph", "db": -3.0, "climax": TELL_CLIMAX},
	"tell_oferta": {"files": ["sfx/tell_oferta.wav"], "bus": "Telegraph", "db": -3.0, "climax": TELL_CLIMAX},
	"bote_golpe": {"files": ["sfx/bote_golpe.wav"], "db": -3.0, "pitch": 0.03},
	"isca_planta": {"files": ["sfx/isca_planta.wav"], "db": -5.0, "pitch": 0.04},
	"verrugas_lanca": {"files": ["sfx/verrugas_lanca.wav"], "db": -5.0, "pitch": 0.04},
	"nuvem_sopro": {"files": ["sfx/nuvem_sopro.wav"], "db": -5.0},
	"oferta_cai": {"files": ["sfx/oferta_cai.wav"], "db": -5.0, "pitch": 0.04},
	"fruta_real": {"files": ["sfx/fruta_real.wav"], "db": -6.0},
	"fruta_falsa": {"files": ["sfx/fruta_falsa.wav"], "db": -4.0, "pitch": 0.04},
	"fome_vazia": {"files": ["sfx/fome_vazia.wav"], "db": -8.0, "gap": 0.25},
	"fome_saciada": {"files": ["sfx/fome_saciada.wav"], "db": -9.0, "gap": 0.2},
	"coroa_ativa": {"files": ["sfx/coroa_ativa.wav"], "db": -6.0},
	"coroa_reflete": {"files": ["sfx/coroa_reflete.wav"], "db": -3.0},
	"irmas_rugido": {"files": ["sfx/irmas_rugido.wav"], "db": -4.0},
	"irmas_dor": {"files": ["sfx/irmas_dor.wav"], "db": -7.0, "pitch": 0.06, "gap": 0.6},
	"phalloides_dor": {"files": ["sfx/phalloides_dor.wav"], "db": -7.0, "pitch": 0.06, "gap": 0.6},
	"pantherina_dor": {"files": ["sfx/pantherina_dor.wav"], "db": -7.0, "pitch": 0.06, "gap": 0.6},
	"bencao_coroa": {"files": ["sfx/bencao_coroa.wav"], "bus": "Music", "db": -3.0},
	# Parte 5 · O Centro / Amanita (sinestesia, chefe final) ---------------------------
	"passo_micelio": {"files": ["sfx/passo_micelio_01.wav", "sfx/passo_micelio_02.wav", "sfx/passo_micelio_03.wav"], "db": -12.0, "pitch": 0.06, "gap": 0.08},
	"tell_anel": {"files": ["sfx/tell_anel.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"tell_esporos_sonho": {"files": ["sfx/tell_esporos_sonho.wav"], "bus": "Telegraph", "db": -3.0, "climax": TELL_CLIMAX},
	"tell_pintas": {"files": ["sfx/tell_pintas.wav"], "bus": "Telegraph", "db": -3.0, "climax": TELL_CLIMAX},
	"tell_raiz": {"files": ["sfx/tell_raiz.wav"], "bus": "Telegraph", "db": -2.0, "climax": TELL_CLIMAX},
	"anel_onda": {"files": ["sfx/anel_onda.wav"], "db": -3.0, "pitch": 0.03},
	"esporos_soltos": {"files": ["sfx/esporos_soltos.wav"], "db": -6.0, "pitch": 0.04},
	"pintas_caem": {"files": ["sfx/pintas_caem.wav"], "db": -5.0, "pitch": 0.04},
	"raiz_irrompe": {"files": ["sfx/raiz_irrompe.wav"], "db": -3.0, "pitch": 0.03},
	"amanita_canto": {"files": ["sfx/amanita_canto.wav"], "db": -4.0},
	"amanita_dor": {"files": ["sfx/amanita_dor.wav"], "db": -7.0, "pitch": 0.05, "gap": 0.6},
	"amanita_fala": {"files": ["sfx/amanita_fala.wav"], "bus": "Voice", "db": -8.0},
	"fala_interrompida": {"files": ["sfx/fala_interrompida.wav"], "db": -4.0},
	# Eco de input: som próprio, fora do Telegraph (não é aviso de ataque do chefe).
	"eco_repete": {"files": ["sfx/eco_repete.wav"], "db": -9.0, "pitch": 0.05, "gap": 0.08},
	"oxalis_abre": {"files": ["sfx/oxalis_abre.wav"], "db": -6.0},
	"bencao_oxalis": {"files": ["sfx/bencao_oxalis.wav"], "bus": "Music", "db": -3.0},
	# Interface ----------------------------------------------------------------------
	"ui_mover": {"files": ["sfx/menu_mover.wav"], "bus": "UI", "db": -4.0, "gap": 0.05},
	"ui_confirmar": {"files": ["sfx/menu_confirmar.wav"], "bus": "UI", "db": -2.0, "gap": 0.05},
	"pausa_abrir": {"files": ["sfx/pausa_abrir.wav"], "bus": "UI", "db": -4.0},
	"pausa_fechar": {"files": ["sfx/pausa_fechar.wav"], "bus": "UI", "db": -4.0},
	"mapa_abrir": {"files": ["sfx/mapa_abrir.wav"], "bus": "UI", "db": -4.0},
	"mapa_fechar": {"files": ["sfx/mapa_fechar.wav"], "bus": "UI", "db": -4.0},
}

# Trilhas em loop. "layer" toca sincronizada por cima (mesma duração): perigo na trilha, fase II no chefe.
const MUSIC = {
	"menu": {"file": "music/menu_principal_loop.ogg", "db": -3.0},
	"verdejante": {"file": "music/musica_verdejante.ogg", "layer": "music/verdejante_perigo.ogg", "db": -4.0, "layer_db": -3.0},
	"fronteira": {"file": "music/musica_fronteira.ogg", "layer": "music/fronteira_perigo.ogg", "db": -4.0, "layer_db": -3.0},
	"rede": {"file": "music/musica_rede.ogg", "layer": "music/rede_perigo.ogg", "db": -4.0, "layer_db": -3.0},
	# Chefe: trilha tensa (batimento, clusters dissonantes, trítono). A versão rítmica anterior segue em assets/audio/music/combate_cordyceps*.ogg.
	"cordyceps": {"file": "music/combate_cordyceps_tenso.ogg", "layer": "music/combate_cordyceps_tenso_fase2.ogg", "db": -3.0, "layer_db": -2.0},
	"flor": {"file": "music/flor_sagrada_encontro.ogg", "db": -4.0},
	# Parte 3
	"campos": {"file": "music/musica_campos.ogg", "layer": "music/campos_perigo.ogg", "db": -4.0, "layer_db": -3.0},
	"claviceps": {"file": "music/combate_claviceps.ogg", "layer": "music/combate_claviceps_fase2.ogg", "db": -3.0, "layer_db": -2.0},
	# Falsa calma do grande coro: o aviso real segue no bus Telegraph e o pulso visual marca o golpe.
	"claviceps_calma": {"file": "music/claviceps_falsa_calma.ogg", "db": -4.0},
	# Parte 4
	"mercado": {"file": "music/musica_mercado.ogg", "layer": "music/mercado_perigo.ogg", "db": -4.0, "layer_db": -3.0},
	"irmas": {"file": "music/combate_irmas.ogg", "layer": "music/combate_irmas_fase2.ogg", "db": -3.0, "layer_db": -2.0},
	# Parte 5
	"centro": {"file": "music/musica_centro.ogg", "layer": "music/centro_perigo.ogg", "db": -4.0, "layer_db": -3.0},
	"amanita": {"file": "music/combate_amanita.ogg", "layer": "music/combate_amanita_fase.ogg", "db": -3.0, "layer_db": -2.0},
	"final_bom": {"file": "music/final_bom.ogg", "db": -4.0},
	"final_ruim": {"file": "music/final_ruim.ogg", "db": -4.0},
}

const AMBIENCE = {
	"floresta": {"file": "ambience/amb_floresta.ogg", "db": -2.0},
	"raizes": {"file": "ambience/amb_raizes.ogg", "db": -2.0},
	"galerias": {"file": "ambience/amb_galerias.ogg", "db": 0.0},
	"ninho": {"file": "ambience/amb_ninho.ogg", "db": -2.0},
	"campo": {"file": "ambience/amb_campo.ogg", "db": -2.0},
	"moinho": {"file": "ambience/amb_moinho.ogg", "db": -2.0},
	"mercado": {"file": "ambience/amb_mercado.ogg", "db": -2.0},
	"porao": {"file": "ambience/amb_porao.ogg", "db": -2.0},
	"centro": {"file": "ambience/amb_centro.ogg", "db": -2.0},
	"camara": {"file": "ambience/amb_camara.ogg", "db": -2.0},
}

# Loops posicionais (AudioStreamPlayer2D), em WAV com loop exato (chunk smpl); range em px a partir da câmera.
const LOOPS = {
	"memoria_seiva": {"file": "loops/memoria_seiva.wav", "db": -9.0, "range": 620.0, "attenuation": 1.6},
	"memoria_madeira": {"file": "loops/memoria_madeira.wav", "db": -9.0, "range": 620.0, "attenuation": 1.6},
	"memoria_sussurro": {"file": "loops/memoria_sussurro.wav", "db": -8.0, "range": 620.0, "attenuation": 1.6},
	"lotus_foco": {"file": "loops/lotus_foco.wav", "db": -14.0, "range": 520.0, "attenuation": 1.8},
	"lotus_oracao": {"file": "loops/lotus_oracao.wav", "db": -10.0},
	"mosca_zumbido": {"file": "loops/mosca_zumbido.wav", "db": -16.0, "range": 900.0, "attenuation": 1.5},
	"memoria_sino": {"file": "loops/memoria_sino.wav", "db": -9.0, "range": 620.0, "attenuation": 1.6},
	"memoria_palha": {"file": "loops/memoria_palha.wav", "db": -8.0, "range": 620.0, "attenuation": 1.6},
	"memoria_moeda": {"file": "loops/memoria_moeda.wav", "db": -9.0, "range": 620.0, "attenuation": 1.6},
	"memoria_pano": {"file": "loops/memoria_pano.wav", "db": -8.0, "range": 620.0, "attenuation": 1.6},
}

const VOICES = {
	"seiva": {"files": ["voice/voz_seiva_01.wav", "voice/voz_seiva_02.wav", "voice/voz_seiva_03.wav", "voice/voz_seiva_04.wav", "voice/voz_seiva_05.wav", "voice/voz_seiva_06.wav", "voice/voz_seiva_07.wav", "voice/voz_seiva_08.wav"], "db": -5.0},
	"flor": {"files": ["voice/voz_flor_01.wav", "voice/voz_flor_02.wav", "voice/voz_flor_03.wav", "voice/voz_flor_04.wav", "voice/voz_flor_05.wav", "voice/voz_flor_06.wav", "voice/voz_flor_07.wav", "voice/voz_flor_08.wav"], "db": -6.0},
}

# Uma entrada por região de Level.REGIONS (mesma ordem): trilha, ambiente, superfície e eco.
const REGION_AUDIO = [
	{"music": "verdejante", "ambience": "floresta", "surface": "musgo", "space": "floresta"},
	{"music": "fronteira", "ambience": "raizes", "surface": "terra", "space": "floresta"},
	{"music": "fronteira", "ambience": "raizes", "surface": "terra", "space": "raizes"},
	{"music": "rede", "ambience": "galerias", "surface": "umido", "space": "caverna"},
	{"music": "fronteira", "ambience": "raizes", "surface": "musgo", "space": "floresta"},
	{"music": "rede", "ambience": "ninho", "surface": "terra", "space": "raizes"},
]

# Acústica do bus Space (reverb), interpolada ao trocar de região: eco de caverna nas galerias.
const SPACES = {
	"floresta": {"room": 0.35, "wet": 0.06, "damping": 0.7, "predelay": 10.0},
	"raizes": {"room": 0.5, "wet": 0.12, "damping": 0.55, "predelay": 25.0},
	"caverna": {"room": 0.85, "wet": 0.32, "damping": 0.35, "predelay": 70.0},
	"ninho": {"room": 0.7, "wet": 0.2, "damping": 0.45, "predelay": 45.0},
	"campo": {"room": 0.3, "wet": 0.05, "damping": 0.75, "predelay": 8.0},
	"celeiro": {"room": 0.55, "wet": 0.15, "damping": 0.5, "predelay": 30.0},
	"moinho": {"room": 0.65, "wet": 0.2, "damping": 0.45, "predelay": 40.0},
	"eira": {"room": 0.45, "wet": 0.1, "damping": 0.6, "predelay": 20.0},
	"praca": {"room": 0.5, "wet": 0.12, "damping": 0.55, "predelay": 22.0},
	"barracas": {"room": 0.4, "wet": 0.09, "damping": 0.65, "predelay": 14.0},
	"porao": {"room": 0.75, "wet": 0.26, "damping": 0.4, "predelay": 55.0},
	"raiz": {"room": 0.6, "wet": 0.16, "damping": 0.5, "predelay": 30.0},
	"aneis": {"room": 0.7, "wet": 0.22, "damping": 0.45, "predelay": 40.0},
	"coracao": {"room": 0.8, "wet": 0.28, "damping": 0.4, "predelay": 60.0},
}

# Parte 3: uma entrada por região de scripts/parte3/level_campos.gd. "low_y" troca superfície e eco
# nos pisos baixos (poço do moinho).
const PART3_REGION_AUDIO = [
	{"music": "campos", "ambience": "campo", "surface": "palha", "space": "celeiro"},
	{"music": "campos", "ambience": "campo", "surface": "palha", "space": "campo"},
	{"music": "campos", "ambience": "moinho", "surface": "terra", "space": "moinho", "low_y": 560.0, "low_surface": "palha", "low_space": "celeiro"},
	{"music": "campos", "ambience": "campo", "surface": "palha", "space": "eira"},
]
# Parte 4: uma entrada por sala/região de scripts/parte4/level_mercado.gd (mesma ordem de REGIONS).
const PART4_REGION_AUDIO = [
	{"music": "mercado", "ambience": "mercado", "surface": "pedra", "space": "praca"},
	{"music": "mercado", "ambience": "mercado", "surface": "madeira", "space": "barracas"},
	{"music": "mercado", "ambience": "porao", "surface": "umido", "space": "porao"},
	{"music": "mercado", "ambience": "mercado", "surface": "pedra", "space": "praca"},
	{"music": "mercado", "ambience": "mercado", "surface": "madeira", "space": "barracas", "low_y": 620.0, "low_surface": "umido", "low_space": "porao"},
	{"music": "mercado", "ambience": "mercado", "surface": "pedra", "space": "praca"},
]
# Parte 5: uma entrada por sala/região de scripts/parte5/level_centro.gd.
const PART5_REGION_AUDIO = [
	{"music": "centro", "ambience": "centro", "surface": "micelio", "space": "raiz"},
	{"music": "centro", "ambience": "centro", "surface": "micelio", "space": "aneis"},
	{"music": "centro", "ambience": "centro", "surface": "micelio", "space": "aneis", "low_y": 620.0, "low_surface": "umido", "low_space": "caverna"},
	{"music": "centro", "ambience": "centro", "surface": "terra", "space": "raiz"},
	{"music": "centro", "ambience": "camara", "surface": "micelio", "space": "coracao"},
	{"music": "centro", "ambience": "camara", "surface": "micelio", "space": "coracao"},
]
const PART5_TELLS = {"anel": "tell_anel", "esporos": "tell_esporos_sonho", "pintas": "tell_pintas", "raiz": "tell_raiz"}
const PART5_STRIKES = {"anel": "anel_onda", "esporos": "esporos_soltos", "pintas": "pintas_caem", "raiz": "raiz_irrompe"}
const PART4_TELLS = {"bote": "tell_bote", "isca": "tell_isca", "verrugas": "tell_verrugas", "nuvem": "tell_nuvem", "oferta": "tell_oferta"}
const PART4_STRIKES = {"bote": "bote_golpe", "isca": "isca_planta", "verrugas": "verrugas_lanca", "nuvem": "nuvem_sopro", "oferta": "oferta_cai"}
const PART3_TELLS = {"coro": "tell_coro", "chuva": "tell_chuva", "ceifa": "tell_ceifa", "salto": "tell_coro", "grande_coro": "tell_grande_coro"}
const PART3_STRIKES = {"coro": "coro_onda", "chuva": "esporao_chuva", "ceifa": "ceifa_corte", "salto": "claviceps_pouso", "grande_coro": "grande_coro_explode"}

# Sinal sonoro de cada memória, conforme o objeto/tema do texto (ata 2.3: pista sem poluir a tela).
const MEMORY_LOOP = {
	"roots": "memoria_seiva", "sap": "memoria_seiva", "bridge": "memoria_seiva",
	"border": "memoria_madeira", "canopy": "memoria_madeira", "rings": "memoria_madeira",
	"echo": "memoria_sussurro", "threshold": "memoria_sussurro",
	# Parte 3: o som combina com o objeto (palha, sino, madeira do moinho, voz no pão).
	"c3_espantalho": "memoria_palha", "c3_espiga": "memoria_palha", "c3_saco": "memoria_palha",
	"c3_sino": "memoria_sino", "c3_moinho": "memoria_madeira", "c3_pao": "memoria_sussurro",
	# Parte 4: moedas e balança tilintam; pano de toldo e sacos farfalham; o jarro sussurra.
	"c4_placa": "memoria_madeira", "c4_cesto": "memoria_pano", "c4_semente": "memoria_pano",
	"c4_balanca": "memoria_moeda", "c4_jarro": "memoria_sussurro", "c4_moeda": "memoria_moeda",
	# Parte 5: a seiva da Rede, a madeira dos anéis e a voz que se repete.
	"c5_semente": "memoria_seiva", "c5_anel": "memoria_madeira", "c5_eco": "memoria_sussurro",
	"c5_pacto": "memoria_pano", "c5_mapa": "memoria_pano", "c5_trono": "memoria_seiva",
}

const ENEMY_SOUNDS = {
	"scout": {"tell": "formiga_aviso", "strike": "formiga_ataque"},
	"spitter": {"tell": "cuspidor_aviso", "strike": "cuspidor_disparo"},
	"fly": {"tell": "mosca_aviso", "strike": "mosca_mergulho"},
}

const BOSS_TELLS = ["tell_raizes", "tell_esporos", "tell_pulso", "tell_mandibulas"]
const BOSS_STRIKES = {"roots": "raizes_irrompem", "spores": "esporos_lancados", "invert": "pulso_inversao", "charge": "investida_mandibulas"}

# Nomes antigos emitidos por world.sound (contrato anterior) -> cues novos.
const LEGACY = {"hurt": "druida_dano", "dash": "dash", "slash": "ataque_espinho", "hit": "golpe_acerta", "lotus": "lotus_salvo", "warning": "fase_dois"}
