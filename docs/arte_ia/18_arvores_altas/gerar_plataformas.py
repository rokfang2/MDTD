# Converte plataformas.json (px da imagem: x, linha de pisar, largura) em "branches" da sala
# arvores em scripts/level_data.gd. Mundo = (px*0,879 - 160, (py-1226)*0,879 + 574).
import json, re
k = 0.87890625
plats = json.load(open('docs/arte_ia/18_arvores_altas/plataformas.json'))
br = ",".join(f"Rect2({(x+10)*k-160:.0f},{(walk-1226)*k+574+4:.0f},{(w-20)*k:.0f},20)" for x, walk, w in plats)
p = 'scripts/level_data.gd'
s = open(p, encoding='utf-8').read()
i = s.index('"id":"arvores"')
j = s.index('"branches":[', i)
e = s.index(']', s.index('Rect2', j))
e = s.index('\n', j)
s = s[:j] + '"branches":[' + br + '],' + s[e:]
open(p, 'w', encoding='utf-8').write(s)
print(br)
