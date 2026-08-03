# Propostas de kit [IMPLEMENTADAS 2026-08-02] — personagens com arte de ataque PRONTA

Os 31 personagens abaixo já têm as quatro sequências de animação completas
(`atk_basico`, `atk_carregado`, `ultimate`, `hud_main`) importadas e registradas
em `combat_animation_pack_2026_07_17.lua`. Eles **animam perfeitamente no combate
e lutam com skill genérica** do catálogo de `Skills.lua`.

STATUS: o usuario aprovou todos os ganchos em 2026-08-02 e os 30 kits foram
implementados em `CharacterKits.lua` (a 20015 ficou de fora por ser arte duplicada
da 20014). Este arquivo passa a ser o registro do que foi combinado.

O texto abaixo e o original, mantido como historico. Ele existia para **vetar ou aprovar o conceito antes** de eu escrever
o kit completo. Vetar um gancho aqui custa uma linha; vetar um kit já escrito e
implementado custa muito mais.

## Como marcar

Troque o status de cada linha:

- `?` — ainda não avaliado (estado inicial de todos)
- `OK` — pode escrever o kit completo com esse gancho
- `NAO` — gancho recusado, preciso propor outro conceito
- `MUDAR: <texto>` — a ideia serve mas com essa alteração

## Regras que valem para todo kit desta lista

1. **Nada de mover personagem de fileira.** Mirar em qualquer fileira é permitido; mover não.
2. **Nada que exija corpo novo em campo** — sem clone-isca, sem invocação, sem pet.
   Multi-golpe representando clones é aceito (é contagem de golpes com FX que já existem).
3. Cada kit tem básico, carregado, ultimate e passiva.
4. A mecânica precisa ser distinta de todos os 69 kits que já existem.

---

## One Piece

| Status | ID | Personagem | Gancho proposto |
|---|---|---|---|
| OK | 20105 | Sabo (Boxe) | **Chamas da Revolução:** cada golpe aquece o alvo; ao terceiro acerto seguido no mesmo inimigo, o golpe vira queimadura que não pode ser curada |
| OK | 20106 | Sabo (Futebol) | **Jogada Ensaiada:** o dano cresce por aliado vivo, e a ultimate distribui o excedente como escudo para o time |
| OK | 20107 | Sabo (Realeza) | **Chefe de Estado-Maior:** não bate forte, mas concede uma ação extra ao aliado mais forte uma vez por batalha |
| OK | 20108 | Sabo (Valentine) | **Irmandade:** vincula-se ao aliado com maior ATK; enquanto os dois viverem, ele copia 25% do dano desse aliado |
| OK | 20013 | Doflamingo (Máfia) | **Fios:** o alvo preso ataca o próprio time na próxima ação e não pode ser curado enquanto estiver preso |
| OK | 20014 | Doflamingo (Trobio) | **Parasita:** cola no alvo; todo dano que Doflamingo sofre é dividido com ele |
| OK | 20015 | Doflamingo (Trobio 2) | *(arte duplicada da 20014 — sugiro remover do elenco em vez de criar kit)* |
| OK | 20016 | Doflamingo (Cantor) | **Palco:** buffa o time enquanto canta, mas fica sem poder atacar durante o efeito |
| OK | 20007 | Buggy (Grimm) | **Corpo em Pedaços:** imune a dano físico direto; só morre por dano contínuo, verdadeiro ou percentual |
| OK | 20008 | Buggy (Trobio) | **Sorte do Palhaço:** todo golpe rola duas vezes e usa o melhor resultado |
| OK | 20009 | Buggy (Trobio 2) | **Faca Voadora:** ataca sempre o inimigo com menos vida, ignorando a linha de frente |
| OK | 20004 | Brook (Cavaleiro) | **Lâmina Gélida:** o corte congela o SP do alvo, que perde o acumulado em vez de perder vida |
| OK | 20006 | Brook (Sans) | **Você Vai Passar Um Mau Bocado:** esquiva garantida do primeiro ataque de cada inimigo, uma vez por inimigo |
| OK | 20011 | Crocodile (Mafioso) | **Areia:** desidrata o alvo — reduz cura recebida e converte a redução em dano verdadeiro |
| OK | 20077 | Mihawk (Cavaleiro) | **O Melhor Espadachim:** dano fixo altíssimo que nunca crita e nunca erra; imune a esquiva e a bloqueio |
| OK | 20031 | Boa Hancock (Maga Batalha) | **Petrificação:** atordoa qualquer inimigo que esteja com bônus ativo; contra quem não tem bônus, causa dano dobrado |
| OK | 20002 | Portgas D. Ace (Verão) | **Fogo que Alastra:** a queimadura salta para o inimigo vizinho quando o alvo morre |
| OK | 20133 | Zoro (Asura Manga) | **Ashura:** a ultimate desfere nove cortes; cada um crita sozinho e o último ignora defesa |
| OK | 20134 | Zoro (Capa Negra) | **Duelo:** escolhe um inimigo no início; contra ele causa +50%, contra o resto −20% |
| OK | 20136 | Zoro (Ronin Negro) | **Sem Mestre:** ganha ATK permanente a cada aliado que cai, incluindo os inimigos derrotados por ele |
| OK | 20055 | Luffy (Miau) | **Sete Vidas:** sobrevive a golpes fatais até 3 vezes, com 1 de vida, mas perde 20% de ATK a cada vez |
| OK | 20056 | Luffy (Molhado) | *(proposta anterior recusada em `KITS_LUFFY_COMPLETOS.md`; preciso de conceito novo)* |
| OK | 20066 | Luffy (Oriental) | **Dragão de Ano Novo:** golpe em linha que cresce a cada inimigo atingido na mesma ação |
| OK | 20088 | Nami (Praia) | *(proposta de trocar posições recusada; preciso de conceito novo)* |
| OK | 20089 | Nami (Professora) | *(proposta anterior recusada; preciso de conceito novo)* |

## Naruto

| Status | ID | Personagem | Gancho proposto |
|---|---|---|---|
| OK | 20112 | Sasuke (Muay Thai) | **Chidori de Contato:** dano que ignora defesa por completo, mas só atinge a linha de frente |
| OK | 20113 | Sasuke (Praia) | **Amaterasu Solar:** queimadura que aumenta conforme a vida que o alvo já perdeu |
| OK | 20116 | Sasuke (Valentine) | **Laço de Ódio:** marca um alvo; se ele morrer, Sasuke recupera vida e SP totais |
| OK | 20095 | Naruto (Forma Padrão) | **Kit-base:** simples e honesto, âncora do personagem (mesmo papel do Luffy Base) |

## Dragon Ball e Jujutsu Kaisen

| Status | ID | Personagem | Gancho proposto |
|---|---|---|---|
| OK | 20117 | Ryomen Sukuna (Original) | **Santuário Malevolente:** domínio sem barreira — causa dano em TODOS os inimigos automaticamente a cada rodada, sem gastar ação. Nada parecido existe no jogo |
| OK | 20018 | Gohan (Original) | **Criança Relutante:** começa muito fraco e ganha dano permanente cada vez que sofre um golpe; é a versão "antes" do Gohan SSJ2 |

---

## Prioridade sugerida

1. **Sukuna (20117)** — o domínio automático em área é a mecânica mais forte e mais ausente do elenco.
2. **Mihawk (20077)** — dano determinístico, sem crítico e sem erro, é um eixo que ninguém ocupa.
3. **Buggy Grimm (20007)** — imunidade a dano físico direto força o jogador a montar time diferente.
4. **Os quatro Sabo** — quatro skins de um personagem sem nenhum kit, o maior buraco individual.

## Observação sobre a 20015

`20014` e `20015` são o mesmo Doflamingo Trobio com arquivos-fonte diferentes
(`doff_trobio.png` e `doffy_trobio.png`). Em vez de inventar dois kits distintos
para arte idêntica, a recomendação é manter um e tirar o outro do elenco ativo,
como já foi feito com outras duplicatas.
