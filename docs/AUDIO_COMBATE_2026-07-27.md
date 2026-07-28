# Revisao de audio do combate - 2026-07-27

## Objetivo

Eliminar a composicao generica que adicionava `sfx_hit_*` a qualquer ataque.
O plano agora separa preparacao, tecnica e contato e usa apenas as camadas
necessarias para a leitura do golpe.

## Fonte autoritativa

- Perfis e excecoes: `cliente/src/app/logic/CombatAudioProfiles.lua`
- Eventos auditados por quadro: `cliente/src/app/logic/CombatFrameAudio.lua`
- Reproducao: `cliente/src/app/logic/CombatAudio.lua`
- Vozes: `cliente/src/app/logic/CharacterAudio.lua`
- Testes: `tools/test_combat_audio.py`

O gerenciador em `gacha-materiais/.../07_PREVIEW_ANIMACOES` agora le esse mesmo
plano. As regras antigas dos comentarios continuam catalogadas, mas nao sao
mais empilhadas automaticamente sobre o audio do runtime.

## Regras de composicao

- Espada/corte: movimento + corte; nunca `sfx_hit_*` nem som de soco.
- Corpo a corpo: movimento + um impacto proporcional a acao.
- Energia/elemento: carga ou tecnica + efeito do elemento; sem pancada fisica.
- Suporte: magia, cura ou escudo; sem impacto ofensivo.
- Dragon Ball: energia, teleporte, Kamehameha e soco da biblioteca Dragon Ball.
- Naruto: jutsu, Rasengan, Rasen Shuriken, Sharingan, Chidori, Amaterasu e
  teleporte do Sasuke apenas em personagens/acoes correspondentes.
- One Piece: Pistola/Bazuca/Gatling do Luffy, corte do Zoro, laser do Kizaru,
  Gura Gura do Barba Branca e Haki em excecoes explicitas.
- Jujutsu Kaisen: expansao do Gojo e fala de ultimate do Sukuna.

## Assets importados

Foram criados 25 MP3 em `cliente/res/sounds/franchise` e
`cliente/res/sounds/voices/franchise`. As fontes vieram das bibliotecas locais
ja revisadas pelo usuario em `A:/Downloads/audios_baixados` e
`C:/Users/admin/Downloads`.

Processamento aplicado: remocao de silencio inicial abaixo de -48 dB,
normalizacao aproximada para -18 dBFS RMS, pico limitado a -1 dBFS, corte para
a janela da animacao e fade-out de 180 ms. Os originais nao foram alterados.

Arquivos principais:

- `franchise/dragon_ball`: `energy_blast`, `kamehameha`, `teleport`, `punch_heavy`.
- `franchise/naruto`: `jutsu_start`, `rasengan`, `rasenshuriken`, `clone`,
  `sharingan`, `chidori`, `teleport_sasuke`, `amaterasu`.
- `franchise/one_piece`: `luffy_pistol`, `luffy_bazooka`, `luffy_gatling`,
  `zoro_slash`, `kizaru_laser`, `whitebeard_gura`, `armament_haki`.
- `franchise/jujutsu`: `gojo_domain`.
- `franchise/common`: `water_splash`, `fire_whoosh`.
- Vozes de acao: Luffy, Naruto e Sukuna.

## Sincronia por quadro

- Foram auditadas 77 folhas dedicadas, com basico, carregado e ultimate: 231 acoes.
- Cinematica: cada quadro inicia a cada 0,175 s.
- Palco: cada quadro inicia a cada 0,092 s.
- O som nasce na mesma troca de textura; mudar a velocidade mantem imagem e audio juntos.
- O retorno visual 6 -> 1 e silencioso e nao duplica impactos.
- Sabo Boxe: basico nos quadros 3/5; carregado 5/6; ultimate 4/5/6.
- Sasuke Muay Thai: impactos fisicos antes da descarga; Chidori no quadro 5.

O inventario completo esta em `docs/TIMELINE_AUDIO_QUADROS_2026-07-27.csv`.

## Cobertura de voz

As cinco vozes nomeadas anteriores continuam disponiveis. Luffy, Naruto e
Sukuna mantem falas especificas por acao. Personagens sem fala propria ficam em
silencio: nenhuma voz generica e associada automaticamente.

## Validacao

```powershell
python tools/test_combat_audio.py
python tools/validate_game.py
```

Gerenciador:

```powershell
cd A:\Projetos\gacha-materiais\animacoes_personagens_pacote_2026-07-17
python _pipeline\sync_battle_manager.py
python _pipeline\validate_battle_manager.py
```

Resultados desta revisao:

- 264 personagens verificados no teste de audio.
- 178 Lua compilados e validacao completa do jogo aprovada.
- 124 personagens e 393 sons validados no gerenciador.
- Zero cruzamento de biblioteca entre franquias nos planos gerados.
- Zero impacto de pancada nos perfis de corte testados.
- Zero vozes genericas no combate e 231 acoes sincronizadas por quadro.

## Revisao de latencia e Haki - 2026-07-28

- O preview agora pre-carrega todos os sons da acao antes de iniciar os quadros.
- Ha 55 ms de preroll e uma compensacao ajustavel de audio, inicialmente 40 ms.
- O controle `Adiantar som` permite calibrar de 0 a 120 ms e fica persistido no navegador.
- O atraso percebido nao e inerente a IA: as causas principais sao decodificacao MP3,
  silencio antes do transiente e agendamento do navegador.
- Cada acao aceita no maximo um tipo de Haki. Esquiva/desvio prioriza Observacao;
  contato fisico prioriza Armamento; Haki do Rei exige uma acao explicitamente ligada
  a pressao, intimidacao ou Haoshoku.
- O runtime tambem elimina qualquer segunda camada de Haki antes da reproducao.
- Na configuracao ativa, apenas Kaido ID 20132 usa Haki: Armamento no carregado e
  na ultimate. Nao ha mistura de dois tipos em nenhuma acao do jogo.
