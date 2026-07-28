-- campaign_data.lua  -- DADO (não código) do modo Campanha.
--
-- 3 capítulos × 5 fases. A última fase de cada capítulo é um CHEFE com uma
-- ceninha (cutscene) antes da luta. Os vilões REUSAM personagens Roxo já
-- existentes no roster (por id) -- a arte/retrato é resolvida em runtime por
-- CharacterData.getById, então se o usuário trocar a arte do personagem, o
-- vilão acompanha. `power` é o poder-alvo absoluto da equipe inimiga; a batalha
-- não copia nem multiplica os atributos atuais do jogador.
--
-- ONDE COLOCAR ARTE FUTURA DE CENA: cada cutscene aceita `bg` (nome de um PNG em
-- res/hud) e `art` (retrato/ilustração do vilão). Se ausentes, cai no fundo/arte
-- padrão do personagem. Basta o usuário/Codex preencher esses campos depois.
return {
    {
        id = "ch1",
        title = "Capítulo 1",
        subtitle = "Mar do Amanhecer",
        stages = {
            { id = "1-1", name = "Praia Perdida",   power = 6000 },
            { id = "1-2", name = "Trilha da Selva", power = 9000 },
            { id = "1-3", name = "Vila Costeira",   power = 13000 },
            { id = "1-4", name = "Emboscada",       power = 18000 },
            { id = "1-5", name = "Guarda do Porto", power = 26000, boss = true, villainId = 13,
                cutscene = {
                    villainId = 13,
                    title = "O Guardião do Porto",
                    lines = {
                        "Então você é o novato de que tanto falam...",
                        "Ninguém passa por este porto sem provar seu valor.",
                        "Saque suas armas. Vou lhe mostrar o verdadeiro mar.",
                    },
                } },
        },
    },
    {
        id = "ch2",
        title = "Capítulo 2",
        subtitle = "Ilhas do Trovão",
        stages = {
            { id = "2-1", name = "Recife Partido",   power = 34000 },
            { id = "2-2", name = "Caverna de Sal",   power = 44000 },
            { id = "2-3", name = "Ponte Suspensa",   power = 56000 },
            { id = "2-4", name = "Templo Afundado",  power = 70000 },
            { id = "2-5", name = "Senhor do Trovão", power = 90000, boss = true, villainId = 17,
                cutscene = {
                    villainId = 17,
                    title = "O Senhor do Trovão",
                    lines = {
                        "Você chegou mais longe do que eu esperava.",
                        "Mas coragem não detém um raio.",
                        "Que a tempestade decida quem merece seguir!",
                    },
                } },
        },
    },
    {
        id = "ch3",
        title = "Capítulo 3",
        subtitle = "A Fortaleza Final",
        stages = {
            { id = "3-1", name = "Muralha Externa",   power = 115000 },
            { id = "3-2", name = "Pátio de Ferro",    power = 145000 },
            { id = "3-3", name = "Salão dos Espelhos", power = 185000 },
            { id = "3-4", name = "Trono Vazio",       power = 235000 },
            { id = "3-5", name = "O Imperador",       power = 300000, boss = true, villainId = 23,
                cutscene = {
                    villainId = 23,
                    title = "O Imperador",
                    lines = {
                        "Poucos ousam pisar na minha fortaleza.",
                        "Menos ainda saem vivos dela.",
                        "Venha, então. Mostre-me se seu nome vale a lenda.",
                        "Este será o seu último passo!",
                    },
                } },
        },
    },
}
