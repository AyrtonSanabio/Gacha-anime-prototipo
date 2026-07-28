# Como trocar as imagens do jogo

Todas as imagens ficam em `cliente/res/hud/`. Abaixo, o que editar em cada caso.
Se você errar o nome ou o arquivo estiver corrompido, o jogo **mostra uma
silhueta e um aviso no console — não trava** (loader à prova de erro).

---

## 1. Personagem de corpo inteiro (o que aparece no hub)

1. Coloque seu PNG em `cliente/res/hud/` — precisa ser **recorte com fundo
   transparente** (o personagem sozinho, sem fundo).
2. Abra `cliente/src/app/logic/CharacterData.lua`, ache o personagem e ponha o
   nome do arquivo no campo `fullbody`:
   ```lua
   fullbody = "meu_personagem.png",
   ```
3. Rode a ferramenta de normalização (deixa do tamanho certo, alinhado pelos pés):
   ```
   python tools/normalize_hero_art.py meu_personagem.png
   ```
   (sem argumento, ela refaz TODOS os personagens do hub de uma vez)
4. Abra o jogo. Pronto.

> A ferramenta apara a margem transparente, escala pra uma tela fixa (480×560) e
> guarda o original em `res/hub/_hub_art_orig/`. Por ser tamanho fixo, qualquer
> arte nova sai **do mesmo tamanho** das outras.

## 2. Retrato (rosto — usado no roster, recrutamento, detalhe)

Mesmo passo 1 e 2, mas no campo `portrait`:
```lua
portrait = "meu_retrato.png",
```
Não precisa rodar a ferramenta — retrato é só um PNG quadradinho (o jogo escala).

## 3. Fundo do hub

Abra `cliente/src/app/music.lua`, na lista `BACKGROUNDS` adicione uma linha:
```lua
{ file = "meu_fundo.png", name = "Meu Fundo" },
```
Aparece automaticamente pra escolher em **Settings**.

## 4. Ícone de item (mochila/loja)

Abra `cliente/src/app/items.lua`, ache o item e edite o campo `img`:
```lua
img = "meu_icone.png",
```

## 5. Faixa de música

`cliente/src/app/music.lua`, lista `TRACKS`:
```lua
{ file = "sounds/minha_musica.mp3", name = "Minha Música" },
```

---

## Resumo do que é fácil

- **Fundo, item, música, retrato**: é só editar a lista/campo e pôr o arquivo. Trivial.
- **Corpo inteiro do hub**: editar o campo + rodar **um comando** (a ferramenta).
  O comando existe porque o Lua/Cocos não sabe aparar margem transparente sozinho.
