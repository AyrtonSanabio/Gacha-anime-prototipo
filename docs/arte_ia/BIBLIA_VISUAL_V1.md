# Bíblia visual para geração externa — v1

Data: 2026-12-05. Projeto: Gacha-anime-prototipo. Estado: PROPOSTA PARA PILOTO;
nenhuma arte nova foi gerada, aprovada ou instalada no jogo por este documento.

## 1. Objetivo e escopo

Criar uma interface de anime colorida, legível e coesa. A personalidade vem da
composição editorial, dos recortes de tinta e das ilustrações; cada botão não
precisa ter uma ornamentação diferente. O personagem e a ação principal devem
ser percebidos antes da decoração.

O pacote principal cobre componentes, navegação, recursos, classes, estados,
fundos, banners, objetos de eventos, efeitos estáticos e conceitos das telas.
Os 177 itens do catálogo têm prompts de reilustração opcionais. A recriação dos
254 personagens é uma expansão opcional separada, com referências individuais.
Nenhum desses arquivos substitui automaticamente o acervo atual.

Habilidades recebem quatro ícones genéricos de fallback (básico, carregado,
ultimate e passiva). As artes específicas já existentes por personagem são
preservadas. Esses ícones pertencem ao detalhe do personagem; não criam uma
janela de seleção de ataque no combate.

Referências internas lidas integralmente: REGRAS_DO_PROJETO.md,
DIRECAO_VISUAL_HIFI_RUSH_2026-07-12.md e
DIRECAO_VISUAL_COLORIDA_2026-08-01.md. A arquitetura e os catálogos foram
consultados. A inspeção visual é por amostragem: capturas históricas de Main e
Roster, não uma revisão visual da build atual. O simulador não foi aberto.

## 2. Linguagem visual proposta

Nome de trabalho: ANIME EDITORIAL COLORIDO. É uma descrição de direção, não um
novo nome oficial para o jogo.

- Ilustração: desenho 2D com contorno limpo, volumes por cel shading e duas ou
  três faixas de sombra. Textura pictórica discreta nos cenários; ícones limpos.
- Interface: grandes planos de grafite ou branco, detalhes em azul-ardósia e
  acento amarelo. Cantos cortados curtos, espessuras consistentes e sombras
  gráficas controladas. Evitar que todos os painéis pareçam páginas rasgadas.
- Textura editorial: retícula muito discreta em regiões decorativas amplas.
  Áreas de números, descrições e rostos ficam limpas.
- Ícones: silhueta forte e um único símbolo principal. Ícones de navegação são
  planos; objetos de inventário são ilustrados em três quartos. São famílias
  distintas, com contorno e paleta compatíveis.
- Cenários: ambiente de anime com perspectiva coerente, luz principal definida
  e espaço negativo planejado para a interface. A interface não faz parte da
  pintura do cenário.
- O multianime aparece nas ilustrações e no conteúdo. A moldura e a navegação
  usam a mesma linguagem em todas as franquias.

## 3. Paleta e função de cada cor

Preservar os tokens atuais como ponto de partida; a geração apenas aproxima
cores. Conferência e ajuste exatos dos HEX pertencem ao acabamento posterior.

AMARELO #FFD000: ação principal e seleção. Usar em áreas pequenas e relevantes.
VERMELHO #D43937: perigo, erro ou destaque de evento. Não concorrer com o botão
principal na mesma região.
GRAFITE #333234: texto em fundo claro e grandes bases escuras.
AZUL-ARDÓSIA #496282: planos secundários e contraponto frio.
BRANCO #FFFFFF: painéis claros, texto invertido e respiro.
PRETO #000000: contorno e separação pontual; não escurecer toda a pintura.

Raridade mantém Branco/prata, Verde, Azul e Roxo conforme os dados do jogo.
Amarelo de seleção é independente da raridade. Não inventar dourado como nova
raridade nem transformar um personagem Branco em Roxo pela aparência do card.
Vida, cura, erro e controle continuam usando a semântica do jogo.

## 4. Composição e legibilidade

Base lógica de referência: 1136 x 640. Masters de cenário e conceito: 1920 x
1080, proporção 16:9. A diferença pequena de proporção será tratada no layout;
essas medidas não alteram a configuração do jogo automaticamente.

- Manter uma ação principal por bloco e uma hierarquia entre título, conteúdo,
  metadados e botão. Área útil sugerida de 5% a partir das bordas em conceitos.
- Nunca desenhar texto pequeno sobre retícula, rosto, arma ou luz estourada.
- Na coleção, usar retrato aproximado legível na grade. Corpo inteiro pertence
  ao detalhe, à formação, ao hub ou ao palco, quando houver espaço adequado.
- Cards de uma mesma grade compartilham tamanho, recorte, linha de nome e
  posição de raridade. Evitar personagens flutuando em escalas incompatíveis.
- Fundo da coleção: centro mais calmo, detalhe nas bordas. Hub: palco central
  livre para seis personagens e navegação nas bordas. Combate: chão contínuo,
  duas áreas de equipe e silhuetas separadas do cenário.
- Conceitos de tela são referências de composição; não serão recortados para
  fingir que uma imagem inteira é uma interface funcional.

## 5. Tipografia e conteúdo dinâmico

Fontes atuais: título em FZYiHei-M20S; corpo em Barlow Condensed Regular e
SemiBold, conforme app/fonts.lua. A escolha final pode ser revista em um passe
próprio de legibilidade. Este pacote não instala fontes ou modifica o código.

Não gravar nomes, preços, estrelas, chances, atributos, moedas disponíveis,
raridades textuais, barras preenchidas ou descrições dentro de uma ilustração.
Esses elementos serão renderizados na engine e permanecerão editáveis.

Os conceitos podem reservar caixas vazias para textos. Os prompts finais não
pedem pseudojaponês, letras decorativas, marcas, logotipos ou marcas-d'água.

## 6. Especificação das peças

CENÁRIO: PNG opaco, master 1920 x 1080. Pintura sem HUD, pessoas, texto ou
menus. A geometria e a zona de respiro constam no prompt individual.

BANNER: PNG opaco, master 1600 x 640. Foco ilustrado em aproximadamente um
terço da composição; outra região com baixo detalhe para texto da engine.
Personagem de franquia só entra com sua referência individual anexada.

ÍCONE DE NAVEGAÇÃO: PNG RGBA, 512 x 512; desenho central ocupando cerca de
70% do quadro, margem transparente. Deve continuar reconhecível a 32–48 px.
Não desenhar uma coleção de ícones numa mesma saída de produção.

ÍTEM ILUSTRADO: PNG RGBA, 512 x 512; objeto em três quartos, sombra curta,
luz superior esquerda. Não incluir moldura, raridade ou quantidade na pintura.
Referência individual obrigatória quando o nome do catálogo for genérico.

PAINEL REDIMENSIONÁVEL: master 1024 x 512, borda contínua, centro uniforme e
cantos preserváveis em 64 px. A preparação de capInsets/nine-slice é trabalho
posterior e precisa ser conferida; uma IA não entrega metadados Cocos prontos.
Um painel opaco e uma moldura vazada são saídas diferentes.

CARD VAZADO: master 768 x 1024 RGBA; moldura frontal, centro transparente e
zonas livres para retrato, nome e marcadores da engine. A raridade é uma camada
separada, não uma cor que exige redesenhar o personagem.

BOTÃO: master 768 x 256, área central limpa e forma compatível com a família
de painéis. Normal, pressionado, selecionado e indisponível derivam da mesma
peça aprovada, mantendo exatamente geometria, alinhamento e margens.

EFEITO ESTÁTICO: master 1024 x 1024 RGBA, sem personagem ou cenário. Trata-se
de uma camada para composição, não de uma animação pronta ou sprite sheet.
Preservar transparência real; um xadrez pintado não é um canal alfa.

Se a IA não oferecer a resolução ou transparência pedidas, gerar na opção
mais próxima e registrar a necessidade de acabamento. Não prometer PNG com
alfa nem arquivo em camadas quando o serviço só exportar uma imagem achatada.

## 7. Referências e dependências

REF_STYLE_APPROVED: prancha escolhida após o piloto PILOTO_ESTILO.
REF_PANEL_APPROVED: painel escolhido após PILOTO_PAINEL.
REF_ICON_APPROVED: ícone escolhido após PILOTO_ICONE.
REF_NAV_APPROVED: pictograma plano escolhido após PILOTO_NAVEGACAO.
REF_BG_APPROVED: cenário escolhido após PILOTO_CENARIO.
REF_ROSTER_APPROVED: conceito da coleção escolhido após PILOTO_COLECAO.

Esses nomes são papéis de referência FUTUROS. Os arquivos aprovados ainda não
existem. Nunca anexar uma imagem aleatória só para preencher o campo.

Referências de identidade de personagens e itens existentes estão no pacote
de referências ou no inventário local. Elas preservam rosto, roupa, objeto e
silhueta; não são uma aprovação automática de sua paleta, resolução ou layout.
Uma IA online não lê caminhos A:/... do seu PC: anexe os arquivos pelo serviço.

Para mudar uma peça: anexar a peça aprovada e pedir somente a alteração
necessária. Não reiniciar o desenho de cada estado com um prompt independente.

## 8. Ordem de geração

LOTE 00 — pilotos: estilo, painel, ícone de objeto, pictograma de navegação,
cenário e conceito da coleção. Gerar separadamente; comparar lado a lado;
escolher os seis resultados de referência.
Uma prancha de estilo pode conter vários exemplos; as peças finais são saídas
individuais, em sua própria resolução.

LOTE 01 — componentes: frames, botões, abas, popups e recipientes de barras.
Primeiro aprovar o estado normal. Derivar os demais estados do mesmo arquivo.

LOTE 02 — ícones: navegação, classes, recursos e estados; revisar grupos pequenos
lado a lado. Corrigir espessura, ângulo e saturação antes de seguir ao grupo seguinte.

LOTE 03 — cenários e banners: referências de estilo e de cenário compartilhadas.
Manter o tema individual de cada lugar sem trocar de linguagem pictórica.

LOTE 04 — objetos de eventos e camadas de efeitos estáticos.
LOTE 05 — conceitos de todas as cenas e do relatório, usando as peças aprovadas.
LOTE 06 — itens do catálogo, opcional e rastreado por chave original.
LOTE 07 — personagens e retratos, opcional; produzir ficha de identidade antes
de cada família. Um novo corpo não é substituição compatível automática de rig,
recorte, animação, posição dos pés ou acervo já aprovado.

O pacote inteiro pode ser preparado agora. A produção em lote começa DEPOIS da
aprovação dos pilotos e respeita dependências. Gerar tudo em uma chamada, data
ou conversa não mantém o estilo por si só e pode desperdiçar o lote completo.

## 9. Controles que devem permanecer estáveis

Registrar provedor, modelo e versão, fluxo, referências anexadas e sua força
quando existir, resolução, formato, seed quando existir e identificação do job.
Não inventar nomes de parâmetros ou valores de força universais. Cada serviço
precisa de adaptação ao seu próprio formulário ou API.

Seed é um controle de variação/reprodução dentro de um fluxo compatível, não
uma trava de estilo. Uma mesma seed não resolve mudanças de assunto, referência,
modelo, resolução ou versão. Fixar principalmente referência visual e processo.

Se o serviço não mantiver referências numa fila, anexá-las explicitamente em
cada job. Reabrir uma conversa não garante que o modelo ainda esteja usando o
mesmo contexto. O JSONL do pacote é uma fila neutra de especificações, não um
payload prometido para a API de um fornecedor específico.

## 10. Acabamento e integração posterior

Conferir silhueta, recorte e transparência em fundo claro e escuro; remover
artefatos e alinhar pivôs e margens. Testar ícones no tamanho final. Ajustar cores
exatas, preparar nine-slice e atlases apenas após escolher a arte. Implementar
hitboxes, textos, barras, estados e animações na engine.

Não recolorir personagens para indicar ausência de seleção. Cinza pode indicar
conteúdo bloqueado. Não animar toda a tela ao mesmo tempo. Não adicionar novas
raridades, efeitos de combate ou regras de jogo para justificar uma ilustração.

## 11. Critérios de aceite por arquivo

1. O resultado segue as referências aprovadas, sem misturar outro acabamento.
2. A silhueta é reconhecível no tamanho de uso.
3. Áreas reservadas a textos e interação estão livres.
4. Perspectiva, luz e espessura são compatíveis com a família.
5. A peça tem apenas o objeto/estado solicitado, sem folha de várias saídas.
6. Rosto, roupa e identificação seguem a referência individual quando aplicável.
7. Não há membros extras, ornamentos sem função ou objetos duplicados.
8. Canais e margens atendem à especificação; xadrez pintado é rejeitado.
9. Não há texto, números, marcas-d'água ou moeda/raridade inventada na pintura.
10. A imagem tem nome, ID, versão, modelo, referências e estado de revisão registrados.
11. Um resultado só vira APROVADO após revisão humana. Geração bem-sucedida não é aceite.
12. A verificação visual na engine é outra etapa; este pacote não a executa.

## 12. Origem e limites

Projeto pessoal de estudo. Franquias, personagens e referências existentes
continuam identificados como materiais de referência. O inventário registra
nomes e arquivos do acervo; não concede direitos sobre franquias e não transforma
o pacote em arte autoral aprovada para publicação.

Este documento é uma proposta de produção externa. Não altera código, save,
balanceamento, backend, fontes instaladas ou assets usados atualmente pelo jogo.
