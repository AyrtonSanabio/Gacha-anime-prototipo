# Plano De Dados E Analytics - gacha-cliente-prototipo

## Entregaveis gerados

- `dashboard-data-analytics.html`: dashboard visual com graficos, tabelas e fluxos.
- `analysis_bundle.json`: pacote completo dos dados calculados.
- `gacha_scenarios.csv`: cenarios de taxa, pity e custo esperado.
- `pull_distribution.csv`: distribuicao de probabilidade por pull.
- `affordability_profiles.csv`: capacidade mensal por perfil de jogador.
- `starup_curve.csv`: curva de fragmentos para star-up.
- `duplicate_fragments.csv`: conversao sugerida de duplicatas.
- `stamina_models.csv`: modelos de regeneracao de energia.
- `analytics_funnel.csv`: funil inicial de produto.
- `kpi_catalog.csv`: catalogo de metricas que devem ser instrumentadas.

## Diagnostico principal

O gacha atual e bom para demonstracao, mas nao para economia final. O hard pity em 5 pulls gera taxa efetiva acima de 22%, e a sorte acumulada nao chega a atuar porque a garantia dispara antes.

## Prioridade de dados

1. Criar eventos estruturados para pull, gasto de moeda, ganho de moeda, personagem obtido, duplicata, star-up, batalha iniciada/concluida e energia gasta.
2. Implementar `Collection.lua` para transformar resultados de gacha em dados persistentes de colecao.
3. Separar configs de rates, custos e rewards em arquivos de dados.
4. Medir funil: abre jogo -> coleta login -> gasta energia -> faz gacha -> evolui personagem -> retorna no dia seguinte.
