# Catálogo do projeto

Levantamento gerado por script, sem alterar nada no jogo. Serve para responder de
imediato perguntas que antes exigiam varrer o código à mão — quem não tem kit,
quem não tem voz, quem não tem animação, qual mecânica está morta.

Dois comandos regeram tudo:

```bash
python tools/catalogar_cobertura.py
python tools/catalogar_mecanicas.py
```

Rode os dois depois de qualquer lote de mudanças; os números abaixo envelhecem.

---

## Onde procurar cada resposta

| pergunta | arquivo |
|---|---|
| o que cada personagem tem e o que falta | `COBERTURA_GERAL.csv` |
| quem não tem kit / voz / animação / rig / som | `PENDENCIA_*.csv` |
| resumo das lacunas com contagem e prioridade | `INDICE.md` |
| o que cada kit usa mecanicamente | `KITS.csv` |
| quem usa cada mecânica, e se o motor a lê | `MECANICAS.csv` |
| famílias de mecânica compartilhada, e kits com ação sem dano | `FAMILIAS.md` |
| arte no disco que ninguém referencia | `PENDENCIA_ASSETS_ORFAOS.csv` |

Nas planilhas, `1` significa "tem" e `0` significa "falta".

---

## Retrato em 2026-08-04

**254 personagens ativos**, dos quais **96 com kit próprio**.

| lacuna | faltam | % do elenco |
|---|---|---|
| sem voz | 249 | 98% |
| sem perfil de áudio | 223 | 88% |
| sem rig | 199 | 78% |
| sem áudio de franquia | 197 | 78% |
| sem animação de ataque | 184 | 72% |
| sem quadros de animação | 184 | 72% |
| sem idle na HUD | 184 | 72% |
| sem áudio por quadro | 181 | 71% |
| **sem kit próprio** | **158** | **62%** |
| sem art_bounds | 0 | 0% |

O `art_bounds` é a única cobertura completa do projeto.

**40 nomes curtos são produzidos por mais de um personagem ativo** — 31 aparecem
como "Luffy", 15 como "Nami", 13 como "Naruto" e "Zoro". A interface desempata
mostrando o tema entre parênteses desde `6e1fa92`.

**376 arquivos de arte em `res/hud` que nenhum Lua do projeto cita.** Vale
conferir antes de apagar qualquer um: alguns podem ser montados por nome em
tempo de execução.

---

## Mecânicas

**96 kits, 189 mecânicas distintas.**

**25 kits têm pelo menos uma ação de ratio 0** — ela não causa dano nenhum e vale
só pelo efeito. Isso é desenho legítimo (a ultimate do Chopper cura em vez de
atacar), mas vira armadilha quando o efeito não existe: foi exatamente o caso do
carregado do Zoro Gutts, que era um passe de turno com zero dano e zero efeito
até `6861e1a`.

### Uma mecânica morta encontrada agora

`cleanse`, usada pela **Nami (Hora do Chá)**. O carregado dela promete *"cura 12%
da vida e remove um efeito negativo"* — a cura acontece, a limpeza nunca. O motor
implementa `cleanseSelf`, `cleanseAll` e `cleanseLowest`, mas não o `cleanse`
simples.

Escapou da varredura de 2026-08-03 porque naquela vez eu procurei pela
*substring* `cleanse`, que casava com as três variantes implementadas. O
catálogo agora compara nome exato de flag.

**Não corrigido** — este trabalho era de organização, sem alterar código. Ela é a
segunda pior personagem do elenco (30,2%), então consertar provavelmente ajuda.

---

## Como o detector de mecânica morta funciona

Ele extrai toda chave declarada nas tabelas de opção do `KitCatalog` e procura,
nos seis arquivos que compõem o motor, qualquer acesso por ponto àquele nome.

A primeira versão restringia os prefixos a `sk.` e `opts.` e apontou `spCost`
como morta — falso positivo, porque ela é lida como `skill.spCost` e
`custom.ultimate.spCost`. Vale lembrar disso ao ler a saída: **o detector aponta
suspeitas, e cada uma precisa ser conferida à mão** antes de virar conserto.

---

## Auditoria dos kits (`tools/auditar_kits.py`)

Confere o que o jogador **lê** contra o que de fato **acontece**.

### Texto promete mais do que o código entrega

| personagem | skill | texto diz | código usa |
|---|---|---|---|
| Temari (Elfa) | Kamaitachi: Três Luas | 120% | **90%** |
| Boa Hancock (Maga Batalha) | Olhar Encantador | 110% | **95%** |
| Luffy (Oriental) | Dança do Dragão | 155% | **120%** |

Nos três o jogador vê um número maior do que recebe. **Não corrigido** — este
trabalho é de organização. Corrigir é escolher um lado: subir o ratio (buff) ou
baixar o texto (correção de UI).

**Falso positivo conhecido:** Sasuke Valentine / Vingança. O texto começa com
*"Causa 330% do ATK contra o Alvo do Ódio; contra qualquer outro, causa 220%"* —
o 330 é o `hateStrike` condicional e o 220 é o ratio. Está correto.

### Regras fixas por id no motor

**75 personagens** têm comportamento escrito direto em `if unit.id == N`, fora do
`KitCatalog`. Quem edita o kit **não enxerga essas regras** — elas não aparecem
em lugar nenhum da declaração.

| personagem | regras fixas |
|---|---|
| Roronoa Zoro (Gutts) | 11 |
| Crocodile (Mafioso 2) | 6 |
| Goku (SSJ) | 6 |
| Vegeta (SSJ Blue) | 5 |
| Goku (Instinto Superior) | 5 |

Lista completa com arquivo e linha em `AUDITORIA_IDS_FIXOS.csv`. Consultar antes
de mexer em qualquer um desses kits.

### Ações de ratio 0

31 ações não causam dano e valem só pelo efeito. **Nenhuma está vazia hoje** —
todas têm pelo menos uma flag que o motor lê. Era exatamente aqui que o carregado
do Zoro Gutts falhava antes de `6861e1a`. Detalhe em
`AUDITORIA_ACOES_SEM_DANO.csv`.

---

# Segunda leva de catálogos

Quatro ferramentas novas, todas só de leitura.

## Estrutura — `tools/catalogar_estrutura.py`

`TELAS.csv`, `DEPENDENCIAS.csv`, `ESTRUTURA.md`.

**159 módulos, 50 telas.**

- **21 telas sem entrada estática** — nenhuma linha do código navega para elas com
  destino literal. Entre elas `WorldBossScene`, `TrialTowerScene`, `LoginScene`,
  `FriendsScene` e os quatro minigames de evento. Parte é alcançada por variável
  (a coluna `destino_dinamico` marca quem navega assim), então a lista é **ponto
  de partida para investigação**, não veredito de tela morta.
- **6 becos sem saída** — telas que não levam a lugar nenhum.
- **1 ciclo de dependência** e **9 módulos que ninguém importa**.
- Módulos mais importados: `ui` (47 vezes, 1.302 linhas), `shared_state` (44),
  `music` (39). Mexer neles atinge quase o projeto inteiro.

A primeira versão do detector acusou 43 telas órfãs de 50. O erro: o projeto tem
**dois** caminhos de navegação — `ui.enterPageScene` (com transição) e
`app:enterScene` (direto) — e eu só lia o primeiro.

## Economia e save — `tools/catalogar_economia.py`

`ECONOMIA.md`, `SAVE.md`.

**33 valores de economia** reunidos de 9 módulos que antes só existiam separados.
Não é exaustivo: pega atribuição direta de número cujo nome remete a custo,
recompensa, limite ou chance. Fórmula e tabela composta ficam de fora.

**789 campos do save** mapeados em dois níveis, com o valor inicial de cada um.
Responde o que falta num save antigo quando um campo novo aparece.

## Textos e docs — `tools/auditar_textos.py`

`TEXTOS.md`, `DOCS.md`.

**1.214 frases distintas.** Terminologia inconsistente em 4 conceitos:

| conceito | como está escrito |
|---|---|
| carregado | **carga** (13) vs **carregado** (9) |
| vida | **vida** (109) vs **HP** (2) |
| escudo | **escudo** (52) vs **barreira** (1) |
| fileira | **linha** (5) vs **fileira** (4) |

`fileira` vs `linha` é a que mais confunde, porque as duas aparecem em quantidade
parecida e o jogo tem os dois conceitos.

**Limitação conhecida:** o extrator pega qualquer string com duas palavras, e
isso inclui dados de roster (nomes de personagem, `"ARTFB Naruto Selecionado"`)
que não são interface. A lista de repetidas é dominada por esses. Para virar
auditoria de UI de verdade, precisaria separar as strings que chegam à tela — o
que exige rastrear cada uma até uma chamada de `label`.

**67 documentos** indexados em `DOCS.md`, com data no nome, idade e se citam
porcentagem. Os que citam número envelhecem rápido: o elenco muda a cada lote de
kits, e vários relatórios em `docs/` já não descrevem o jogo atual.
