# Plano — Fase 6

> Documento de planejamento gerado a partir de uma instrução única e grande do
> usuário (2026-07-04). Quebra a instrução em tarefas rastreáveis, com ordem
> de execução e justificativa. Consultar `REGRAS_DO_PROJETO.md` pras
> restrições do projeto (elas continuam valendo pra toda tarefa aqui).

## Pedido original (resumo fiel, por tópico)

1. Botão de mutar música em Settings não funciona.
2. Adicionar mais fotos de personagem — usuário tem várias genéricas em Downloads.
3. Trocar som de dano de batalha por algo "mais legal" — procurar como é no jogo original.
4. Ícones feios em: Ninja, Bag, Recruit, Shop, Quest, Fight, Ninja School, Trial Room — trocar por ícones reais do jogo.
5. Mais opções de música pra escolher em Settings.
6. Procurar ícone REAL (do dump do jogo) de moeda, stamina e diamante — **proibido** usar as fotos geradas por IA do usuário recortadas como substituto; tem que ser asset genuíno do jogo-fonte.
7. Opção de trocar o background (papel de parede) do hub em Settings.
8. Trocar o ícone de Friends.
9. Inventário fiel ao jogo original — hoje tem pouco espaço e nenhuma categoria.
10. Ícone/imagem do Trial Room está espelhado — girar 45° à esquerda.
11. Conferir se a fonte de letra é a mesma do jogo original; se não for, trocar pela original.
12. Adicionar som ao clicar em Recharge / Benefit / Pack / Event.
13. Bug: jogo abre direto em Battle em vez de Login.
14. Elementos da LoginScene mal posicionados.
15. Reconstruir a tela "Ninja" (roster/formação) fiel à imagem de referência enviada: filtro All/Owned/Not-owned, rolagem, mesmo alinhamento/proporção; clicar num personagem abre painel com skills, upgrade de estrela, artefatos e experiência.
16. Adicionar banners de personagem (estilo gacha promocional).
17. Criar evento de "roleta" (lottery wheel) atrás de um personagem, baseado em algo equivalente que já exista nos arquivos do dump.

## Achado crítico durante a investigação inicial

O item 13 (jogo abre em Battle) já tem causa raiz confirmada: `cliente/src/main.lua`
está com `:run("BattleScene")` em vez de `:run("LoginScene")`. Isso é regressão
minha — o script de teste (`test_scene.ps1`) edita esse `:run()` pra trocar de
cena durante os testes visuais, e antes disso era inofensivo porque
`runtime/win32/src` era só uma CÓPIA. Depois que troquei pra junção NTFS
(sessão anterior, pra resolver o problema de sincronização manual), esse
arquivo passou a ser o mesmo arquivo de sempre — e a edição de teste ficou
permanente. Preciso: (a) corrigir `main.lua` agora, (b) corrigir o script de
teste pra sempre restaurar o `:run()` original depois de tirar o screenshot,
pra isso nunca mais vazar pro jogo real.

## Achado de risco a observar (item 2 — fotos em Downloads)

Dei uma olhada rápida na pasta Downloads do usuário. Os arquivos de imagem lá
têm nomes no padrão `<hash>~tplv-tnf8g33v4j-watermark-v2_<id>.image.png` —
esse é o padrão de nome de arquivo de imagens baixadas do TikTok. Ainda não
vi o conteúdo de nenhuma. Antes de usar qualquer uma no jogo, vou abrir e
conferir cada uma (Restrição #6 do projeto) — se alguma mostrar um personagem
de franquia reconhecível (do jogo-fonte ou de qualquer outra), ela fica de
fora (Restrição #1), mesmo que o usuário ache que é "genérica".

## Tarefas quebradas (com tags de categoria)

| # | Tarefa | Categoria |
|---|---|---|
| T1 | Corrigir `main.lua` (volta pra LoginScene) + corrigir `test_scene.ps1` pra nunca mais vazar isso | Bug de regressão (meu) |
| T2 | Corrigir botão de mutar música (Settings) | Bug |
| T3 | Corrigir alinhamento da LoginScene | Bug |
| T4 | Pesquisar no dump: ícones reais de Ninja/Bag/Recruit/Shop/Quest/Fight/Ninja School/Trial Room | Pesquisa de asset |
| T5 | Pesquisar no dump: ícones reais de moeda/stamina/diamante (sem usar fotos do usuário) | Pesquisa de asset |
| T6 | Pesquisar no dump: ícone real de Friends | Pesquisa de asset |
| T7 | Pesquisar no dump: fonte de letra original, comparar com a atual | Pesquisa de asset |
| T8 | Pesquisar no dump: sons de dano de batalha alternativos | Pesquisa de asset |
| T9 | Pesquisar no dump: template de evento "roleta" de personagem já existente | Pesquisa de asset |
| T10 | Aplicar ícones/fonte/som pesquisados em T4-T8 | Aplicação |
| T11 | Girar imagem do Trial Room 45° à esquerda | Correção visual |
| T12 | Adicionar mais opções de música em Settings | Feature pequena |
| T13 | Adicionar opção de trocar background em Settings | Feature pequena |
| T14 | Som ao clicar em Recharge/Benefit/Pack/Event | Feature pequena |
| T15 | Adicionar fotos de personagem de Downloads (com verificação de conteúdo) | Conteúdo |
| T16 | Reconstruir tela "Ninja"/Roster fiel à referência (filtros, rolagem, painel de detalhe com skills/estrela/artefato/exp) | Feature grande |
| T17 | Reconstruir Inventário fiel ao original (espaço + categorias) | Feature grande |
| T18 | Banners de personagem (gacha promocional) | Feature grande |
| T19 | Evento de roleta de personagem (baseado em T9) | Feature grande |

## Fluxo de execução (ordem + por quê)

**Bloco 1 — Parar o sangramento (regressões que afetam o uso normal agora)**
T1 → T2 → T3.
Motivo: T1 é bug que eu introduzi e quebra a experiência básica do jogo
(abrir e cair direto numa batalha no lugar do login). Não faz sentido
construir feature nova em cima de um estado quebrado. T2/T3 são baratas e
estão na mesma tela (Settings/Login), resolvo juntas.

**Bloco 2 — Uma rodada de pesquisa no dump (destrava várias tarefas de uma vez)**
T4 + T5 + T6 + T7 + T8 + T9 juntas.
Motivo: são todas "vasculhar o dump e achar o asset certo" — mesmo tipo de
trabalho (grep/find + abrir e conferir conteúdo), mais eficiente fazer de
uma vez do que interromper 6 vezes depois. T9 (template de roleta) entra
aqui porque é pré-requisito de pesquisa da feature T19 lá no fim.

**Bloco 3 — Aplicar o que a pesquisa achou + correções visuais pontuais**
T10 + T11.
Motivo: depois de saber quais ícones/fonte/sons existem de verdade, é troca
mecânica de arquivo — rápido de aplicar em lote. T11 (girar Trial Room) entra
junto por ser outra correção visual pontual na mesma leva de testes.

**Bloco 4 — Expansão do Settings + sons de hub**
T12 + T13 + T14.
Motivo: Settings já existe, é extensão natural (mais faixas de música +
seletor de background). T14 é isolada e rápida, encaixa no mesmo lote de
teste.

**Bloco 5 — Conteúdo novo (fotos de personagem)**
T15.
Motivo: decisão de conteúdo que pode precisar de ida-e-volta com o usuário
(se eu achar algo que não pode entrar, preciso perguntar antes de seguir) —
melhor fazer depois da limpeza básica, não no meio dela.

**Bloco 6 — As duas reconstruções grandes de tela**
T16 → T17.
Motivo: são os itens de maior escopo (nova UI + sistemas novos: skills,
estrela, artefato, experiência pro roster; categorias novas pro inventário).
Faço o Roster primeiro porque a imagem de referência do usuário é
específica sobre esse fluxo, e o Inventário reaproveita padrões de grid que
eu já vou ter acabado de construir pro Roster.

**Bloco 7 — Features novas de fim de funil**
T18 → T19.
Motivo: banners de personagem (T18) são extensão do sistema de Recruit que
já existe. O evento de roleta (T19) é a feature mais nova/especulativa —
depende do que a pesquisa T9 achar no dump, e faz mais sentido ser o último
item porque é o mais isolado (não quebra nada existente se demorar mais).

## Por onde vou começar

**T1** — corrigir `main.lua` (voltar pra `LoginScene`) e corrigir o
`test_scene.ps1` pra restaurar o `:run()` original depois de cada teste, pra
essa regressão não se repetir. É bug que eu causei, é rápido de corrigir, e
bloqueia qualquer verificação visual normal do resto do trabalho.
