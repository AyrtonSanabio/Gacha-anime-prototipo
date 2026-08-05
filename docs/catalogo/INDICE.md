# Catalogo de cobertura

Gerado por `tools/catalogar_cobertura.py`. **254 personagens ativos**, dos quais **96 com kit proprio**.

Planilha completa: `COBERTURA_GERAL.csv` (uma linha por personagem, uma coluna por recurso, `1` = tem, `0` = falta).

## Lacunas

| lacuna | faltam | % | o que significa | arquivo |
|---|---|---|---|---|
| Sem Voz | **249** | 98% | sem grito proprio | `PENDENCIA_SEM_VOZ.csv` |
| Sem Audio Perfil | **223** | 88% | sem som por acao | `PENDENCIA_SEM_AUDIO_PERFIL.csv` |
| Sem Rig | **199** | 78% | sem articulacao | `PENDENCIA_SEM_RIG.csv` |
| Sem Audio Franquia | **197** | 78% | sem som tematico do anime | `PENDENCIA_SEM_AUDIO_FRANQUIA.csv` |
| Sem Animacao Ataque | **184** | 72% | sem perfil de animacao de ataque | `PENDENCIA_SEM_ANIMACAO_ATAQUE.csv` |
| Sem Quadros Animacao | **184** | 72% | perfil existe mas as imagens nao estao no disco | `PENDENCIA_SEM_QUADROS_ANIMACAO.csv` |
| Sem Idle | **184** | 72% | sem respiro animado na HUD | `PENDENCIA_SEM_IDLE.csv` |
| Sem Audio Quadro | **181** | 71% | sem som sincronizado ao quadro | `PENDENCIA_SEM_AUDIO_QUADRO.csv` |
| Sem Kit | **158** | 62% | usa o ataque generico de Skills.lua | `PENDENCIA_SEM_KIT.csv` |
| Sem Art Bounds | **0** | 0% | sem ancora: a arte pode ficar desalinhada no palco | — |

## Nomes que colidem na interface

40 nomes curtos sao produzidos por mais de um personagem ativo. A interface desempata mostrando o tema entre parenteses.

- **Boa Hancock** — 2 personagens
- **Brook** — 4 personagens
- **Buggy** — 2 personagens
- **Chunin da Folha** — 2 personagens
- **Crocodile** — 3 personagens
- **Donquixote Doflamingo** — 2 personagens
- **Dracule Mihawk** — 2 personagens
- **Franky** — 2 personagens
- **Gaara** — 2 personagens
- **Gohan** — 3 personagens
- **Goku** — 4 personagens
- **Hinata Hyuga** — 2 personagens
- **Ino Yamanaka** — 3 personagens
- **Itachi Uchiha** — 3 personagens
- **Kabuto Yakushi** — 3 personagens
- **Kiba Inuzuka** — 2 personagens
- **Koby** — 2 personagens
- **Monkey D. Luffy** — 31 personagens
- **Nami** — 15 personagens
- **Naruto Uzumaki** — 13 personagens
- **Neji Hyuga** — 2 personagens
- **Nico Robin** — 7 personagens
- **Ninja ANBU** — 4 personagens
- **Ninja Mascarado** — 2 personagens
- **Portgas D. Ace** — 2 personagens
- **Roronoa Zoro** — 13 personagens
- **Sabo** — 4 personagens
- **Sakazuki** — 2 personagens
- **Sakura Haruno** — 3 personagens
- **Samurai do Pais do Ferro** — 3 personagens
- **Sanji** — 5 personagens
- **Sasuke Uchiha** — 9 personagens
- **Satoru Gojo** — 5 personagens
- **Shikamaru Nara** — 2 personagens
- **Shino Aburame** — 2 personagens
- **Tashigi** — 2 personagens
- **Temari** — 2 personagens
- **Tony Tony Chopper** — 2 personagens
- **Trafalgar Law** — 2 personagens
- **Usopp** — 2 personagens

## Por classe

| classe | total | com kit | sem kit |
|---|---|---|---|
| suporte | 56 | 15 | 41 |
| tank | 53 | 24 | 29 |
| atk | 52 | 22 | 30 |
| skill | 50 | 18 | 32 |
| assassino | 43 | 17 | 26 |
