# Indice da documentacao

## Fonte canonica

Leia estes arquivos antes de editar:

1. `../REGRAS_DO_PROJETO.md`: restricoes operacionais e caminhos.
2. `PROTOCOLO_ASSISTENTES.md`: Git, commits e divisao de trabalho.
3. `ARCHITECTURE.md`: camadas, dependencias e fluxo de dados.
4. `CHARACTER_SYSTEM.md`: fonte unica de leitura de personagens.
5. `COMBAT_PRESENTATION_ARCHITECTURE.md`: apresentacao do combate.
6. `COMBAT_TIMELINE.md`: timeline, quadros, reacao e audio.
7. `../tools/validation/README.md`: organizacao da suite de validacao.

Em caso de contradicao, a ordem acima e a prioridade. Decisoes explicitamente
marcadas como armadilha no protocolo nao podem ser alteradas por uma limpeza.

## Especificacoes ativas

- `IOS_TESTE_PESSOAL.md`: compilacao remota gratuita, IPA pessoal e recursos locais.
- `IOS_AUDITORIA_RECURSOS_2026-12-06.md`: hashes do ZIP, artes lidas no iPhone e scripts dos IPAs.
- `COMBATE_6X6.md`
- `DESIGN_HABILIDADES_PERSONAGENS.md`
- `KITS_LUFFY_COMPLETOS.md`
- `KITS_NAMI_APROVADOS.md`
- `KITS_TANKS_APROVADOS.md`
- `PROPOSTAS_KITS_ARTE_PRONTA.md`
- `PALCO_DE_BATALHA_2026-07-23.md`

## Relatorios historicos

Arquivos com uma data no nome sao fotografias de uma etapa. Use-os como
evidencia e contexto, nao como inventario atual. Contagens de personagens,
assets, audios e grupos de teste nesses arquivos podem estar desatualizadas.

Os CSVs e JSONs em `docs` sao resultados de auditoria. A fonte executavel
continua sendo o codigo e os catalogos em `cliente/src/app`.

## Proposta visual para geracao externa

- `arte_ia/BIBLIA_VISUAL_V1.md`: proposta de estilo e contratos tecnicos; aguarda pilotos.
- `arte_ia/PACOTE_PROMPTS_V1.md`: entrega portatil, contagens e uso dos prompts externos.
- `arte_ia/APLICACAO_PILOTOS_V1.md`: integracao dos seis pilotos, origem dos PNGs e verificacao no cliente.
- `arte_ia/INTEGRACAO_LOTES_V1.md`: aplicacao incremental dos lotes, revisao por hash e itens que aguardam encaixe.
- `arte_ia/MOLDURAS_ITENS_2026-12-06.md`: molduras de mochila e lojas, preservando as ilustracoes dos itens.
