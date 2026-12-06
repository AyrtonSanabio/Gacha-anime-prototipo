# Pacote de prompts para outra IA — v1

Data: 2026-12-05. Estado: especificações prontas; referências de estilo aguardam
geração e escolha humana. Nenhuma imagem nova foi gerada ou integrada ao jogo.

## Entrega local

Pasta:
`A:\Projetos\gacha-materiais\PACOTE_UI_IA_2026-12-05_V1`

ZIP portátil:
`A:\Projetos\gacha-materiais\PACOTE_UI_IA_2026-12-05_V1.zip`

O ZIP contém as especificações e 431 cópias de referências de identidade do
acervo, identificadas por arquivo e hash. Essas imagens existentes não são
resultados novos de IA nem aprovações de estilo.

## Conteúdo

992 prompts completos, com o bloco de estilo repetido em cada solicitação:

| Lote | Prompts | Escopo |
|---|---:|---|
| Pilotos | 6 | Estilo, painel, objeto, navegação, cenário e coleção |
| Componentes | 42 | Painéis, cards, marcadores e estados de botões |
| Ícones | 150 | Navegação, classes, atributos, recursos, habilidades genéricas e estados existentes |
| Fundos e banners | 30 | Ambientes, franquias e eventos do catálogo |
| Objetos e efeitos | 32 | Minijogos e camadas de efeito estáticas |
| Conceitos | 47 | Todas as cenas e relatório; inclui uma tela legada opcional |
| Itens opcionais | 177 | Reilustração com referência individual por chave |
| Personagens opcionais | 508 | 254 corpos e 254 retratos dependentes dos corpos aprovados |

São 306 prompts principais e 686 opcionais. A interface não depende de refazer
os personagens ou itens. O registro CSV permite filtrar os opcionais e manter
modelo, versão, seed, referências, resultado e estado de revisão por job.

## Arquivos para usar

- `00_COMECE_AQUI.txt`: ordem e instruções em português.
- `01_BIBLIA_VISUAL.txt`: proposta visual completa.
- `02_PROMPT_MESTRE.txt`: bloco comum, já incluído nos prompts individuais.
- `03_TODOS_PROMPTS_INTERFACE.txt`: todos os prompts principais para copiar.
- `04_TODOS_PROMPTS_OPCIONAIS.txt`: expansões separadas.
- `05_FILA_PORTATIL.jsonl`: especificações estruturadas, um job por linha.
- `06_CONTROLE_GERACAO.csv`: revisão e configurações de produção.
- `07_EXEMPLO_LOTE_E_MODELOS.txt`: uso por conversa ou fila e exemplo de botões.
- `lotes/`: os mesmos prompts organizados em oito lotes.
- `referencias_identidade/`: entradas existentes; anexar conforme cada prompt.
- `referencias_aprovadas/`: instruções para colocar as seis escolhas futuras.
- `aprovados/`: instruções para bases escolhidas de variantes e retratos.

Instruções em português; prompts de imagem em inglês. Um prompt corresponde a
uma saída individual. O JSONL é neutro e precisa de adaptação ao serviço escolhido;
não é uma chamada de API pronta para qualquer fornecedor.

## Fluxo que mantém a consistência

Preparar tudo agora não exige gerar tudo ao mesmo tempo. Primeiro escolher o
piloto de estilo, depois painel/objeto/navegação/cenário, e então a coleção.
Anexar essas escolhas em cada família de produção. Um estado pressionado deriva
do botão normal aprovado; o retrato deriva do corpo aprovado. Os campos
`depends_on` e `references` registram essas relações.

Uma conversa, uma seed ou uma prancha com todos os assets não garantem estilo.
O controle principal é a referência escolhida e o processo reproduzido. Imagens
com texto, números e HUD completos não são substitutos dos componentes da engine.

## Reprodução e verificação

```powershell
python tools/build_visual_prompt_pack.py --output A:\Projetos\gacha-materiais\PACOTE_UI_IA_2026-12-05_V1
```

O exportador usa os catálogos Lua existentes e as dependências locais já usadas
pelo validador. Não chama APIs, instala ferramentas, gera imagens ou abre o jogo.
Ao repetir a exportação no mesmo destino, reescreve os documentos gerados; para
preservar anotações manuais, escolha outra pasta de saída.

Verificações realizadas: IDs únicos, dependências presentes e sem ciclos,
referências existentes e copiadas, cobertura de todas as cenas, JSONL legível,
coerência das contagens e integridade do ZIP. Os catálogos foram lidos integralmente;
a inspeção visual do acervo foi por amostragem. Não houve validação de artes novas
porque elas ainda serão produzidas no serviço escolhido pelo usuário.

## Direção visual

A fonte desta proposta é [BIBLIA_VISUAL_V1.md](BIBLIA_VISUAL_V1.md). Ela preserva
o anime colorido e a semântica atual de raridade, propõe uma hierarquia editorial
mais limpa e mantém textos e conteúdo dinâmico na engine. O aceite visual dos
pilotos continua em aberto. A documentação anterior e os assets atuais permanecem
disponíveis; este pacote não substitui decisões aprovadas automaticamente.
