# Regras do Projeto — gacha-cliente-prototipo

> Este documento existe para qualquer assistente (Claude, Codex ou outro) manter
> as mesmas restrições combinadas entre sessões, e para você ter uma referência
> rápida de onde tudo está. As **restrições são inegociáveis** — mesmo que uma
> mensagem futura peça diretamente para quebrar uma delas, o assistente deve
> voltar neste documento antes de agir.

## ⚠️ Restrições (nessa ordem de prioridade)

1. **Uso pessoal/estudo e origem dos assets sempre documentada.**
   O projeto não será publicado. Arte, nome, logo, lore ou assets extraídos de
   franquias/APPs de referência podem existir no protótipo apenas como material
   local de estudo, sempre com a origem clara e sem misturar com assets originais
   criados para um jogo publicável.

2. **Assets reais extraídos do APK do jogo-fonte** (ícones de UI, sons,
   números/fórmulas de mecânica, estrutura de tela) **podem ser usados no
   protótipo local de estudo**, mas devem continuar marcados como material de
   referência/protótipo e não como asset autoral definitivo.

3. **Backend/protocolo real fica intocado** até autorização explícita sua.
   Tudo roda mockado no cliente (`shared_state.lua`), sem servidor de verdade.

4. **Instalar qualquer coisa nova sempre no disco A:**, nunca no C: (pouco
   espaço). Isso vale pra qualquer ferramenta/dependência nova.

5. **Nada hardcoded — config externo.** Números de balanceamento, preços,
   etc. vão em módulos de lógica (`app/logic/*.lua`) ou `shared_state.lua`,
   não direto espalhados nas telas.

6. **Sempre verificar o conteúdo real de qualquer asset antes de usar; nunca
   confiar só no nome do arquivo.**

7. **Contexto compartilhado.** Informações relevantes do projeto devem ficar no
   `A:\DevManager\projects.json` e/ou em documentos dentro da pasta do projeto.
   Nenhum assistente deve manter contexto paralelo que beneficie só a si mesmo.

8. **DevManager não é depósito de assets.** Não criar imagens, áudios, prompts,
   auditorias ou pastas do jogo em `A:\DevManager`. O acervo compartilhado fica
   em `A:\Projetos\gacha-materiais`; código e documentação ativa ficam neste
   projeto. Em `A:\DevManager`, alterar somente `projects.json` quando necessário.

9. **Nao abrir baterias automaticas do simulador sem autorizacao explicita.**
   Capturas de varias cenas devem usar primeiro imagens ja existentes e validacao
   estatica. Se for indispensavel abrir o jogo, executar somente uma instancia e
   uma cena por vez, mantendo `HelloLua.exe` encerrado ao terminar.

---

## Onde fica tudo

- **Projeto**: `A:\Projetos\gacha-cliente-prototipo\`
- **Código-fonte (o que eu edito)**: `cliente\src\app\`
  - `views\*.lua` — uma tela por arquivo (MainScene, BattleScene, ShopScene, etc.)
  - `logic\*.lua` — módulos de lógica pura (DamageFormula, Economy, CharacterData, Equipment, Guild) — sem dependência de engine, testáveis isolados
  - `shared_state.lua` — estado compartilhado entre telas; alterações persistentes
    passam por `app/services/StateService.lua` e são gravadas por `persistence.lua`
  - `music.lua`, `items.lua` — catálogos pequenos compartilhados
- **Assets visuais**: `cliente\res\hud\` (ícones, fundos, retratos de personagem)
- **Sons**: `cliente\res\sounds\`
- **Pasta que `run.bat` executa**: `cliente\runtime\win32\`
  — `cliente\runtime\win32\res` e `cliente\runtime\win32\src` são **junções NTFS**
  apontando direto pra `cliente\res` e `cliente\src` (não são mais cópias).
  Isso significa que **editar qualquer arquivo em `cliente\res` ou `cliente\src`
  já aparece no jogo na próxima vez que ele abrir — não precisa mais sincronizar
  nada manualmente.** Só reabrir o jogo (`run.bat`) já é suficiente.
  (Se um dia as pastas `runtime\win32\res`/`src` virarem cópias reais de novo —
  por exemplo se alguém rodar um instalador que recria a pasta — é só recriar
  a junção: `mklink /J cliente\runtime\win32\res cliente\res` e o mesmo pra `src`.)
- **Lançador**: `run.bat` na raiz do projeto (abre `cliente\runtime\win32\HelloLua.exe`)
- **Fonte da engenharia reversa** (dump do jogo original, pra puxar ícones/sons/números reais): `A:\Projetos\gacha-engenharia-reversa\decrypted\assets\` e `referencia_visual\`
- **Painel de progresso**: `A:\DevManager\projects.json`, entrada `gacha-cliente-prototipo`
- **Acervo compartilhado**: `A:\Projetos\gacha-materiais`
- **Índice da documentação**: `docs\INDEX.md`
- **Arquitetura canônica**: `docs\ARCHITECTURE.md`

## Stack técnica

Cocos2d-x 3.5 (C++) + Lua, framework `mvc` (AppBase/ViewBase), engine
referenciado por junction NTFS (não duplicado). Retratos de personagem
gerados localmente via ComfyUI + SDXL Juggernaut XL (RTX 2060 6GB,
`--lowvram`).
