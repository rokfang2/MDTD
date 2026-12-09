te# Pedido: fundos da fase 1 (da floresta ao formigueiro)

Os fundos das salas novas de `docs/fases/parte1_floresta_e_formigueiro.md`, todos no estilo do santuário.

## Anexe sempre
- `referencias/estilo_santuario.png`: o **estilo** (pixel, contorno, cores, luz).
- `referencias/druida_escala.jpg`: só para o **tamanho do pixel**. Ele não entra no fundo.

## Regras que valem para todos
- **Sem chão.** O jogo desenha o chão e as plataformas por cima, em alturas diferentes em cada sala. O **terço de baixo** da imagem é só mato escuro, raízes e sombra, sem uma linha de chão marcada.
- **O meio da altura é mais calmo**, com menos contraste, porque é onde o druida e os inimigos andam e precisam aparecer.
- **As bordas da esquerda e da direita continuam uma na outra.** As salas são mais largas que uma tela, então eu repito a imagem na horizontal. Ele não vai acertar a emenda, mas tudo bem: eu conserto.
- Formato **16:9 deitado**, sem personagens, sem texto e sem marca d'água.

## Sala mais larga que uma tela: fazer em partes
Pedir uma imagem "maior" não funciona. O Gemini entrega sempre mais ou menos o mesmo tamanho; se a imagem fica mais larga, ele só deixa o pixel mais fino, e o fundo perde o pique do santuário.

O jeito é **continuar a imagem**: depois que o fundo da sala for aprovado, mande-o de volta com:

> Continue este cenário **para a direita**, como se a câmera andasse para o lado: a borda esquerda da nova imagem começa exatamente onde esta termina. Mesmo estilo, mesmo tamanho de pixel, mesma altura do horizonte e mesma luz. Sem chão, sem personagens, sem texto e sem marca d'água. Formato 16:9 deitado.

Repita com a última parte até ter telas suficientes para a sala e salve como `bosque_2.png`, `bosque_3.png` etc. Eu junto as partes e escondo as emendas.

## Como conduzir
- Use **uma conversa só**, na ordem abaixo. Cada fundo sai do anterior, assim a floresta muda aos poucos.
- Depois de **2 ou 3 tentativas ruins**, abra uma conversa nova, anexe as referências e o último fundo aprovado.
- Salve cada fundo aprovado em `prontos/`, com o nome indicado, e me avise. Eu meço o pixel, ajusto para 1280×720, conserto a emenda e coloco no jogo.

---

## 1. Bosque → `prontos/bosque.png`

> A primeira imagem é um cenário do meu jogo em pixel art. A segunda é o personagem principal, só para você ver o tamanho do pixel.
>
> Desenhe **outro cenário da mesma floresta, no mesmo estilo**, como se fosse o mesmo artista: o mesmo tamanho de pixel, o mesmo contorno escuro, as mesmas cores quentes e a mesma luz dourada entrando entre as árvores.
> - É **a floresta logo depois desse lugar**, mais aberta: **sem as colunas, sem a escada e sem o lago**.
> - Árvores grossas com cipós e samambaias, como na primeira imagem, e flores lilás espalhadas.
> - **Sem chão:** o terço de baixo é só mato escuro, raízes e sombra.
> - O meio da altura é mais calmo, porque é onde os personagens andam.
> - As bordas da esquerda e da direita devem poder continuar uma na outra.
>
> Formato 16:9 deitado, sem personagens, sem texto e sem marca d'água.

## 2. Árvores altas → `prontos/arvores_altas.png`

> Agora, a mesma floresta, no mesmo estilo, num trecho de **árvores muito mais altas**: troncos enormes que sobem e **saem pelo topo da imagem**, com galhos e cipós lá no alto e a luz descendo de cima, como se as copas estivessem bem acima. Mantenha o resto: sem chão, o meio mais calmo e as bordas emendando. Formato 16:9 deitado, sem personagens, sem texto e sem marca d'água.

## 3. Mirante → `prontos/mirante.png`

> Agora, no mesmo estilo, a vista **do alto das copas**: o personagem está em cima das árvores e vê a floresta inteira lá embaixo, até o horizonte.
> - Céu aberto ao entardecer, dourado, com nuvens.
> - Lá embaixo, um mar de copas verdes. **Bem longe, à direita, a floresta fica roxa e escura**, com cogumelos gigantes brilhando em ciano e violeta: é para onde o personagem vai depois.
> - **Galhos grossos e folhagem** cortando as bordas da imagem, bem perto, mais escuros.
> - Sem personagens, sem texto e sem marca d'água. Formato 16:9 deitado.

Aqui não precisa emendar as bordas: é uma sala de uma tela só.

## 4. Fronteira → `prontos/fronteira.png`

Anexe também `prontos/bosque.png`.

> A terceira imagem é a floresta do jogo. Desenhe **a mesma floresta, no mesmo estilo**, no lugar onde **a contaminação começa**:
> - os **primeiros fungos** aparecem nos troncos e no mato: cogumelos pequenos com brilho ciano e violeta e fios brancos finos subindo pelas raízes;
> - a cor começa a mudar: **à esquerda ainda é a floresta dourada; para a direita, a luz esfria** e entra um pouco de roxo nas sombras;
> - as plantas da direita parecem mais murchas.
>
> Mantenha as regras: sem chão, o meio mais calmo e as bordas emendando. Formato 16:9 deitado, sem personagens, sem texto e sem marca d'água.

*Obs.:* aqui a imagem tem lado (dourada à esquerda e roxa à direita), então a emenda ao repetir vai aparecer. Se a sala for larga, eu faço a mudança aos poucos ao longo dela.

## 5. Além (área contaminada) → `prontos/contaminada.png`

> Agora, a mesma floresta **tomada pelos fungos**:
> - **cogumelos gigantes** no lugar de algumas árvores, troncos cobertos de fungo e fios brancos ligando tudo, como uma rede;
> - outra paleta: **violeta, roxo escuro e magenta**, com **brilho ciano** saindo dos cogumelos e esporos flutuando no ar;
> - quase nada do dourado; a luz agora vem dos fungos.
>
> Mesmo estilo de pixel. Sem chão, o meio mais calmo e as bordas emendando. Formato 16:9 deitado, sem personagens, sem texto e sem marca d'água.

## 6. Ruínas → `prontos/ruinas.png`

> Agora, no mesmo estilo, um lugar **embaixo da floresta**: o personagem desceu por uma abertura no chão e encontrou **ruínas antigas**.
> - **Pedra trabalhada**, do mesmo tom de pedra das colunas da primeira imagem, com raízes descendo do teto e musgo.
> - **Um altar de pedra** no centro, com um brilho dourado fraco em cima.
> - **À direita, uma porta grande em arco**, com um **símbolo gravado em cima** (um círculo com raízes saindo dele). **O vão da porta fica vazio e escuro**, porque eu ponho a porta separada.
> - Luz dourada entrando de cima, pela abertura, e o resto na penumbra.
>
> Sem chão. Formato 16:9 deitado, sem personagens, sem texto e sem marca d'água.

## 6b. Porta das ruínas → `prontos/porta_ruinas.png`

> Desenhe só a **porta de pedra fechada** que encaixa no arco da imagem anterior: duas folhas de pedra pesada, com o mesmo símbolo do círculo com raízes no meio, dividido entre as duas folhas. Mesmo estilo de pixel. Vista de frente, inteira, nada cortado na borda, **fundo magenta liso (#FF00FF)**, sem texto e sem marca d'água.

Ela fica separada porque abre depois do chefe. Eu faço o movimento de abrir.

## 7. Entrada principal → `prontos/entrada_formigueiro.png`

Anexe também `prontos/ruinas.png` e `prontos/contaminada.png`.

> A terceira imagem são ruínas do meu jogo; a quarta é a floresta contaminada.
> Desenhe a **entrada de um formigueiro gigante** no meio da floresta contaminada (quarta imagem), no mesmo estilo:
> - um morro de terra enorme, e **na frente uma construção de pedra**: um portal **com a mesma pedra e o mesmo símbolo gravado das ruínas** (terceira imagem). Quem fez as ruínas fez esta entrada;
> - a pedra está **rachada e coberta de fungo**, com fios brancos saindo de dentro;
> - o vão do portal é escuro e leva para dentro do morro.
>
> Sem chão. Formato 16:9 deitado, sem personagens, sem texto e sem marca d'água.

## 8. Formigueiro → `prontos/formigueiro.png`

O formigueiro é um labirinto, maior que a tela para os lados e para baixo. Por isso, o fundo dele é uma **parede que repete nas duas direções**, e não uma cena.

> Desenhe, no mesmo estilo de pixel, **a parede de dentro de um formigueiro gigante**, para ficar atrás dos túneis:
> - terra batida escura, em camadas, com pedrinhas e raízes finas;
> - **fios de fungo brancos** e alguns cogumelos pequenos brilhando em ciano, espalhados sem formar nada no centro;
> - bem escuro e uniforme, sem luz vindo de nenhum lado;
> - **as quatro bordas continuam uma na outra**, para repetir como azulejo.
>
> Formato **quadrado**, sem personagens, sem texto e sem marca d'água.

## 9. Ninho → `prontos/ninho.png`

Anexe também `prontos/formigueiro.png` e `prontos/ruinas.png`.

> A terceira imagem é a parede do formigueiro; a quarta, as ruínas. Desenhe a **câmara do ninho**, no fundo do formigueiro, no mesmo estilo:
> - uma câmara grande e fechada, com teto em cúpula, de terra;
> - **tomada pelo fungo**: fungo grosso cobrindo as paredes, fios brancos pendurados, cogumelos brilhando em ciano e violeta;
> - casulos e ovos velhos grudados nas paredes;
> - **à esquerda, restos da mesma pedra das ruínas**, com um arco que leva de volta a elas.
>
> É a sala do chefe: deixe **o meio vazio e mais escuro**, para a luta aparecer bem. Sem chão. Formato 16:9 deitado, sem personagens, sem texto e sem marca d'água.

---

## Se vier errado
- **Pixel mais fino que o do santuário:** "use pixels maiores, do mesmo tamanho da primeira imagem, com menos detalhe".
- **Veio com chão:** "tire o chão: o terço de baixo é só mato escuro e sombra". Se ele insistir, pode mandar assim: eu escureço a parte de baixo.
- **Apareceu um personagem ou um texto:** pode mandar, que eu apago. Se for grande, peça de novo.
- **Mudou o estilo** (ficou liso, realista ou pintado demais): abra conversa nova e comece pelo último fundo aprovado.
