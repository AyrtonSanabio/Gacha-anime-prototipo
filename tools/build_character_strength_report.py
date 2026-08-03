"""Combina as simulacoes de vitoria e utilidade em um relatorio auditavel."""

from __future__ import annotations

import csv
import statistics
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
WIN_CSV = DOCS / "balanceamento_habilidades.csv"
UTILITY_CSV = DOCS / "valor_de_utilidade.csv"
OUT_MD = DOCS / "RELATORIO_FORCA_PERSONAGENS_2026-08-03.md"
OUT_CSV = DOCS / "ranking_forca_personagens_2026-08-03.csv"

WIN_WEIGHT = 0.45
UTILITY_WEIGHT = 0.55


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle, delimiter=";"))


def number(value: str) -> float:
    return float(value.replace(",", "."))


def main() -> int:
    win_rows = read_csv(WIN_CSV)
    utility_rows = read_csv(UTILITY_CSV)
    utility_by_id = {int(row["id"]): row for row in utility_rows}

    wins = [number(row["taxa_vitoria"]) for row in win_rows]
    utilities = [number(row["indice_utilidade"]) for row in utility_rows]
    win_mean, win_sd = statistics.mean(wins), statistics.pstdev(wins)
    utility_mean, utility_sd = statistics.mean(utilities), statistics.pstdev(utilities)

    ranking: list[dict[str, object]] = []
    for row in win_rows:
        character_id = int(row["id"])
        win_rate = number(row["taxa_vitoria"])
        # Luffy Base e a propria regua neutra e, por definicao, tem utilidade 0.
        utility = number(utility_by_id[character_id]["indice_utilidade"]) \
            if character_id in utility_by_id else 0.0
        win_z = (win_rate - win_mean) / win_sd
        utility_z = (utility - utility_mean) / utility_sd
        score = 50 + 10 * (WIN_WEIGHT * win_z + UTILITY_WEIGHT * utility_z)
        ranking.append({
            "id": character_id,
            "personagem": row["personagem"],
            "classe": row["classe"],
            "indice_composto": round(score, 2),
            "taxa_vitoria": round(win_rate, 2),
            "indice_utilidade": round(utility, 2),
            "vida_restante_media": round(number(row["vida_restante_media"]), 2),
            "rodadas_medias": round(number(row["rodadas_medias"]), 2),
        })
    ranking.sort(key=lambda item: float(item["indice_composto"]), reverse=True)

    fields = list(ranking[0].keys())
    with OUT_CSV.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, delimiter=";")
        writer.writeheader()
        writer.writerows(ranking)

    def table(rows: list[dict[str, object]], reverse_position: bool = False) -> list[str]:
        lines = [
            "| # | Personagem | Classe | Indice | Vitoria | Utilidade | Vida final |",
            "|---:|---|---|---:|---:|---:|---:|",
        ]
        for position, item in enumerate(rows, 1):
            lines.append(
                "| {} | {} | {} | {:.2f} | {:.2f}% | {:+.2f} | {:.2f}% |".format(
                    position, item["personagem"], item["classe"],
                    item["indice_composto"], item["taxa_vitoria"],
                    item["indice_utilidade"], item["vida_restante_media"],
                )
            )
        return lines

    lines = [
        "# Ranking de forca dos personagens - 2026-08-03",
        "",
        "## Metodologia",
        "",
        f"- Nivel 50; {len(ranking)} personagens com kit; equipes 6v6 aleatorias.",
        "- Vitoria: 400 batalhas por personagem, metade em cada lado do campo.",
        "- Utilidade: 300 pares com a mesma equipe e os mesmos inimigos, trocando apenas",
        "  o personagem focal pelo Luffy Base, que funciona como kit neutro.",
        f"- Indice composto: {WIN_WEIGHT:.0%} do z-score de vitoria + "
        f"{UTILITY_WEIGHT:.0%} do z-score de utilidade, centralizado em 50.",
        "- Luffy Base recebe utilidade zero porque ele e a propria regua do teste.",
        "- O combate usa o BattleConfig atual: 50 SP iniciais, metade da barra padrao.",
        "- Com 400 batalhas, resultados perto de 50% tem margem amostral aproximada",
        "  de 5 pontos percentuais para 95% de confianca.",
        "- Empates proximos devem ser lidos como faixa, nao como diferenca absoluta.",
        "",
        "## 20 mais fortes",
        "",
    ]
    lines.extend(table(ranking[:20]))
    lines.extend(["", "## 20 mais fracos", ""])
    lines.extend(table(list(reversed(ranking[-20:]))))

    lines.extend([
        "",
        "## Por que o topo esta vencendo",
        "",
        "- **Chopper Natal e Sakura Praia:** cura percentual recorrente, limpeza,",
        "  escudos e protecao contra morte mantem o time inteiro ativo. Chopper e",
        "  o maior desvio do elenco: +55,79 de utilidade e 77% de vitorias.",
        "- **Vegeta SSJ Blue, Barba Branca e Kaido:** combinam vida alta com reducao",
        "  de dano, escudos, cura e escalamento. Eles nao apenas sobrevivem; tambem",
        "  convertem pressao recebida em dano, SP ou contra-ataques.",
        "- **Zoro Ano Novo:** a ultimate anula basicos e carregados contra toda a",
        "  equipe por uma rodada e ainda contra-ataca. Em 6v6 isso intercepta muitas",
        "  acoes e gera SP, multiplicando seu valor.",
        "- **Doflamingo Mafia:** confusao converte a acao inimiga em dano contra o",
        "  proprio time, enquanto bloqueio de cura e dano em area aceleram a luta.",
        "- **Goku Instinto Superior:** 50% de esquiva total sem teto, ganho de SP por",
        "  esquiva e contra-ataque tornam defesa, recurso e dano a mesma mecanica.",
        "- **Hinata Patins Gelo:** a sequencia pode chegar a 64 golpes; a ultimate",
        "  soma ate 512% de dano, drena muito SP e ignora escudo.",
        "- **Naruto Carnaval:** recebe escalamento permanente a partir das acoes do",
        "  combate. Doze unidades alimentam a mecanica rapido demais no formato 6v6.",
        "- **Nami Praia e Luffy Angelical:** negacao de ultimate, revive, escudos e",
        "  amplificacao coletiva produzem valor que a taxa de dano isolada nao mede.",
        "- **Goku SSJ:** com 50 SP inicial, chega cedo a transformacao de +1000% ATK",
        "  e critico garantido; a perda de vida ainda nao compensa esse pico.",
        "",
        "## Por que o fundo esta perdendo",
        "",
        "- **Zoro Gutts:** depende da linha de frente e de protecao acumulada, mas tem",
        "  menos vida que os tanques do topo e uma ultimate cara de 120 SP.",
        "- **Nami Hora do Cha, Bruxa e Cantora:** dependem, respectivamente, de cura",
        "  inimiga, janelas de buffs e uma ultimate aliada aleatoria a 70%. Em equipes",
        "  aleatorias essas condicoes falham ou entregam retorno inconsistente.",
        "- **Ino Pascoa:** controlar a ultimate rival custa a proxima acao e deixa Ino",
        "  recebendo dano dobrado; o risco supera o controle obtido pela IA.",
        "- **Sasuke The Last e Naruto Forma Padrao:** oferecem principalmente dano",
        "  direto, sem sustain, controle ou reset suficiente para competir com o topo.",
        "- **Sasuke Cavaleiro:** paga vida para formar escudo e recebe 50% mais dano",
        "  sem ele. A IA frequentemente abre uma janela de vulnerabilidade fatal.",
        "- **Luffy Capoeira, Jiu Jitsu e Taekwondo:** dependem de proc aleatorio, alvo",
        "  correto ou ultimate de 150 SP. O retorno chega tarde ou varia demais.",
        "- **Zoro Natal e Cavaleiro Sombrio:** roubo de buff e presa aleatoria sao",
        "  matchup-dependentes; muitas partidas nao oferecem o alvo que o kit precisa.",
        "- **Sabo Boxe:** ataque base baixo e combo recursivo de 50% produzem menos",
        "  consistencia que dano em area, controle ou protecao garantida.",
        "",
        "## Dez melhores por classe",
        "",
    ])
    for class_name in ("atk", "tank", "skill", "suporte", "assassino"):
        class_rows = [row for row in ranking if row["classe"] == class_name][:10]
        lines.extend([f"### {class_name}", ""])
        if len(class_rows) < 10:
            lines.append(f"O elenco atual possui apenas {len(class_rows)} personagens nesta classe.")
            lines.append("")
        lines.extend(table(class_rows))
        lines.append("")

    class_counts = {}
    for row in ranking[:20]:
        class_counts[row["classe"]] = class_counts.get(row["classe"], 0) + 1
    lines.extend([
        "## Leitura rapida",
        "",
        "- O topo combina protecao coletiva, cura percentual, negacao de recursos e",
        "  mecanicas que escalam com as 12 acoes de um combate 6v6.",
        "- O fundo concentra kits condicionais: dependem de cura inimiga, buffs",
        "  inimigos, formacao especifica ou varias rodadas de preparacao.",
        "- Distribuicao do top 20: " + ", ".join(
            f"{name}={count}" for name, count in sorted(class_counts.items())
        ) + ".",
        "- O relatorio mede a IA atual. Um jogador escolhendo alvo e momento da ultimate",
        "  pode elevar personagens condicionais que a IA usa de forma subotima.",
        "",
    ])
    OUT_MD.write_text("\n".join(lines), encoding="utf-8")
    print(f"Personagens: {len(ranking)}")
    print(f"Relatorio: {OUT_MD}")
    print(f"CSV: {OUT_CSV}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
