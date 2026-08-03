# Remoção de elenco — 2026-08-03

São **40 personagens** retirados do elenco ativo. Nenhum deles tem
kit próprio nem animação de ataque, então a remoção não perde jogabilidade
nem arte animada.

A arte e a entrada de roster de cada um foram copiadas para
`cliente/_arquivo_elenco/`, fora de `cliente/res` — o jogo não carrega essa
pasta e ela não entra no pacote, mas fica versionada para reativação futura.

## Arquivos a editar

| Arquivo | O que fazer |
|---|---|
| `logic/roster_naruto_artfb.lua` | remover as entradas dos ids 11xxx listados |
| `logic/roster_one_piece_extracted.lua` | remover as entradas dos ids abaixo de 106 |
| `logic/character_identity_overrides.lua` | remover os overrides correspondentes |
| `logic/BattleFacing.lua` | remover as exceções órfãs: 11001, 11026, 11070, 11071 |

> `logic/Skills.lua` contém `id = 99` num teste interno. É fixture, não
> referência de personagem — não mexer.

## Por que não quebra o save

`shared_state.lua` já filtra o save por `filterActiveCharacterIds`: quem sai
do catálogo é removido de `ownedCharacters` e dos slots de formação, sem
apagar o resto do progresso. A remoção deve ser feita **no roster**, nunca
no save.

**Aceite:** conta que possuía um removido continua abrindo; o slot de
formação é limpo em vez de quebrar; `validate_game.py` passa.

## Lista completa

| ID | Personagem | Anime | Raridade |
|---|---|---|---|
| 26 | Vista | One Piece | Branco 3★ |
| 32 | Babe (Mr. 4) | One Piece | Branco 3★ |
| 40 | Zephyr (Braco Mecanico) | One Piece | Verde 4★ |
| 50 | Laki | One Piece | Verde 4★ |
| 51 | Helmeppo | One Piece | Roxo 5★ |
| 52 | Morgan (Mao de Machado) | One Piece | Verde 4★ |
| 53 | Jango | One Piece | Branco 3★ |
| 54 | Soldado da Marinha (Rifle) | One Piece | Branco 3★ |
| 55 | Oficial da Marinha (Lutador) | One Piece | Azul 4★ |
| 97 | Sabo (Noir) | One Piece | Roxo 5★ |
| 99 | Robin (Casaco Preto) | One Piece | Azul 4★ |
| 104 | Sanji (Traje Preto) | One Piece | Verde 4★ |
| 11001 | Sasuke (Chamas) | Naruto | Roxo 5★ |
| 11025 | Ninja Mascarado (Investida) | Naruto | Branco 3★ |
| 11026 | Ninja Mascarado (Ataque) | Naruto | Branco 3★ |
| 11030 | Samurai do Pais do Ferro (Guarda 1) | Naruto | Branco 3★ |
| 11031 | Samurai do Pais do Ferro (Guarda 2) | Naruto | Branco 3★ |
| 11032 | Samurai do Pais do Ferro (Guarda 3) | Naruto | Branco 3★ |
| 11034 | Sasuke Shippuden | Naruto | Roxo 5★ |
| 11035 | Ninja Cinza | Naruto | Branco 3★ |
| 11037 | Hayate Gekko | Naruto | Branco 3★ |
| 11038 | Might Guy | Naruto | Branco 3★ |
| 11039 | Kiba Inuzuka e Akamaru | Naruto | Verde 4★ |
| 11040 | Anciao Shinobi | Naruto | Branco 3★ |
| 11041 | Gaara | Naruto | Roxo 5★ |
| 11042 | Gaara (Ataque) | Naruto | Azul 4★ |
| 11043 | Kiba Inuzuka (Patrulha) | Naruto | Verde 4★ |
| 11059 | Naruto Uzumaki (Pergaminho) | Naruto | Branco 3★ |
| 11061 | Neji Hyuga (Chunin) | Naruto | Branco 3★ |
| 11062 | Ninja ANBU (Raposa) | Naruto | Branco 3★ |
| 11063 | Ninja ANBU (Agilidade) | Naruto | Branco 3★ |
| 11064 | Chunin da Folha (Espada) | Naruto | Branco 3★ |
| 11065 | Ninja ANBU (Mascara Branca) | Naruto | Branco 3★ |
| 11066 | Chunin da Folha (Oculos) | Naruto | Branco 3★ |
| 11067 | Saisu Kamano | Naruto | Branco 3★ |
| 11069 | Chunin Comum 09 | Naruto | Branco 3★ |
| 11070 | Yugao Uzuki | Naruto | Branco 3★ |
| 11071 | Chunin Comum 11 | Naruto | Branco 3★ |
| 11072 | Chunin Comum 12 | Naruto | Branco 3★ |
| 11078 | Shizune | Naruto | Azul 4★ |
