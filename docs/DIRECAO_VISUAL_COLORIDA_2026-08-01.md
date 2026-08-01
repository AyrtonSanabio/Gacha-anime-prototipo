# Direcao visual colorida - 2026-08-01

## Objetivo

O cliente deixa de usar preto e branco como estado normal. A linguagem de manga
continua disponivel em molduras, hachuras e composicoes, mas cor, movimento e
contraste passam a comunicar valor, raridade, disponibilidade e foco.

## Contrato de conforto

- Personagens obtidos aparecem coloridos. Cinza fica reservado para conteudo
  bloqueado ou indisponivel.
- Cor de raridade deve ser consistente: Branco/prata, Verde, Azul e Roxo.
- Brilho cresce com a raridade. Efeito visual nunca altera chance ou resultado.
- Animacoes ociosas de interface devem ser pequenas, lentas e desencontradas.
- Botoes precisam dizer a acao; imagens promocionais precisam oferecer uma rota.
- Paineis ilustrados nao podem encobrir conteudo interativo por ordem de desenho.
- A estetica manga e uma textura editorial, nao uma justificativa para retirar cor.

## Mudancas aplicadas

### Recruit

- Orbes agora sao redesenhados na cor real, em vez de depender de `setColor` em
  vertices ja gravados pelo `DrawNode`.
- Raridades Azul e Roxo recebem halo pulsante; Roxo ganha halo externo dourado.
- O falso alarme dourado permanece puramente visual e continua limitado.
- Seletor e pools usam o salao luminoso `fundo_recruit_gacha.png`.
- Naruto prioriza Naruto Seis Caminhos no seletor, Itachi ANBU no pool normal e
  Sasuke Muay Thai no premium.

### Crew

- Todo personagem obtido permanece colorido.
- Foco continua legivel por escala, contorno dourado e estrelas amarelas.
- Personagens ainda nao obtidos permanecem acinzentados.

### Mochila

- Itens flutuam dois ou tres pixels e respiram entre 2,5% e 4% de escala.
- Fases desencontradas evitam que a grade inteira pulse ao mesmo tempo.
- Nome, borda e linha de detalhe usam a cor da raridade.

### Shop e Belly Market

- Corrigida a grade do Shop que era renderizada atras do painel branco.
- Cards do Shop agora mostram raridade por cor e identificacao textual.
- Belly Market ganhou ofertas numeradas, cores por tier, preco e beneficio
  separados e movimento discreto nos produtos.

### Banner do hub

- Rotacao limitada as capas principais curadas de cada franquia.
- Moldura propria, preenchimento sem faixa vazia, categoria e contador de paginas.
- Navegacao manual e botao `ABRIR RECRUIT`.

## Verificacao

`tools/validate_game.py` possui o grupo `ui_comfort_contract`. Ele impede
regressoes dos contratos acima sem abrir o simulador ou tocar no save real.
