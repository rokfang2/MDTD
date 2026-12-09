# Pedido: inimigos da fase 1 no estilo do santuário

## Quem são
O jogo tem hoje 3 tipos de inimigo na fase 1, todos ainda na arte antiga. Mais o chefe do ninho, que fica para depois.

| No código | Quantos | O que faz | Proposta de visual |
|---|---|---|---|
| `scout` | 12 | anda e morde | **formiga batedora** infectada |
| `spitter` | 6 | cospe de longe | **formiga cuspidora**, com um saco de esporos nas costas |
| `fly` | 3 | voa | **mosca ou mariposa** infectada |

**A regra de cor:** o fundo é quente (verde, marrom e dourado). Os inimigos levam a cor da **contaminação**, violeta e ciano do fungo, para saltarem do fundo e para o jogador ler logo "isso é inimigo".

## Como conduzir (para cada inimigo)
1. **Desenho:** o inimigo **ao lado do druida**, na mesma imagem. Assim o tamanho do pixel e a escala saem iguais, e eu recorto só o inimigo.
2. **Animações:** quando o desenho estiver aprovado, na mesma conversa, peça a folha de animação.
3. Baixe pelo **botão de download**, e não por print. Salve em `prontos/`.

## Anexe sempre
- `../14_fundos_fase1/referencias/estilo_santuario.png`: o estilo (cores, contorno e luz).
- `../14_fundos_fase1/referencias/druida_escala.jpg`: o druida, para o tamanho do pixel e a escala.

---

## 1. Formiga batedora: desenho → `prontos/formiga_desenho.png`

> A primeira imagem é um cenário do meu jogo em pixel art. A segunda é o personagem principal, no mesmo estilo.
>
> Desenhe **o personagem da segunda imagem de pé, à esquerda, exatamente como ele é**, e **ao lado dele, à direita, um inimigo**: uma formiga batedora infectada por um fungo, de lado, virada para a esquerda (encarando o personagem).
>
> A formiga:
> - tem **uns 40% da altura do personagem**: chega mais ou menos na cintura dele, e é mais comprida do que alta;
> - corpo de formiga marrom-escuro, quase preto, com o brilho de casca;
> - **o fungo tomou conta dela**: placas e pequenos cogumelos **violeta** saindo das costas e da cabeça, e fios brancos finos entre as juntas;
> - **olhos ciano brilhando**, iguais aos olhos do personagem, mas frios e sem pupila;
> - mandíbulas grandes, que deixam claro que ela morde.
>
> Mesmo estilo de pixel art das duas imagens: **o mesmo tamanho de pixel**, contorno escuro de 1 pixel e sombreado simples. **Fundo magenta liso (#FF00FF)**, sem cenário, sem texto e sem marca d'água.

## 1b. Formiga batedora: animações → `prontos/formiga_folha.png`

> Agora desenhe só a formiga (sem o personagem), com o **mesmo desenho, as mesmas cores e o mesmo tamanho**, numa folha de animação **virada para a direita**, em 4 linhas:
> 1. **andando:** 6 quadros, com as patas alternando;
> 2. **aviso antes de atacar:** 3 quadros, em que ela recua, abre as mandíbulas e os olhos brilham mais forte;
> 3. **mordida:** 3 quadros, em que dá um bote curto para a frente;
> 4. **morte:** 4 quadros, em que tomba de costas e se desfaz em esporos violeta.
>
> A mesma formiga em todos os quadros, com as patas na mesma linha de chão. Espaço igual entre os quadros, nada cortado na borda. Fundo magenta liso (#FF00FF), sem texto e sem marca d'água.

---

## 2. Formiga cuspidora → `prontos/cuspidora_desenho.png`, `prontos/cuspidora_folha.png`
Use o mesmo pedido da formiga, trocando a descrição por:
> uma formiga **maior e mais lenta**, com um **saco de esporos violeta inchado nas costas**, que brilha em ciano por dentro; a boca é um tubo curto que cospe.

Nas animações, troque a mordida por:
> **cuspe:** 4 quadros, em que o saco incha, ela ergue a cabeça e cospe uma bolinha de esporos para a frente.

Peça também a bolinha à parte:
> o **projétil**: uma bolinha de esporos violeta com miolo ciano, em 4 quadros girando, no mesmo tamanho de pixel.

## 3. Voador → `prontos/voador_desenho.png`, `prontos/voador_folha.png`
> uma **mariposa infectada**, do tamanho da formiga, com asas marrons rasgadas, cogumelos violeta no corpo e olhos ciano; ela voa parada no ar, batendo as asas.

Animações: **voando** (4 quadros, só as asas), **aviso** (2 quadros) e **mergulho** (2 quadros).

---

## Se vier errado
- **Pixel mais fino que o do druida:** "use pixels do mesmo tamanho do personagem, maiores, com menos detalhe".
- **Inimigo grande demais:** "a formiga chega só até a cintura do personagem".
- **Cores do fundo no inimigo (verde e dourado):** "o inimigo é escuro, com violeta e ciano do fungo; nada de verde nem dourado nele".
