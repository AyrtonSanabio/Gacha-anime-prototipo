local DAY = 24 * 60 * 60

return {
    {
        id = "developer_mail_system",
        sender = "Equipe de Desenvolvimento",
        subject = "O correio foi renovado",
        body = "Agora voce pode ler mensagens, arquivar avisos e controlar anexos antes que expirem.",
        expiresIn = 90 * DAY,
        trigger = {
            type = "once",
            dedupeKey = "developer:mail_system:v1",
        },
    },
    {
        id = "daily_login_reward",
        sender = "Equipe de Recompensas",
        subject = "Login diario concluido",
        body = "O premio do dia {{day}} foi entregue: {{reward}}.",
        expiresIn = 7 * DAY,
        trigger = {
            type = "event",
            event = "daily_login_claimed",
            dedupeKey = "daily_login",
        },
    },
    {
        id = "first_battle_milestone",
        sender = "Mestre de Combate",
        subject = "Primeira batalha registrada",
        body = "Seu historico de combate comecou. A aba Dados da Formacao acompanha seu desempenho.",
        expiresIn = 30 * DAY,
        trigger = {
            type = "milestone",
            path = { "statistics", "battles", "total" },
            atLeast = 1,
            dedupeKey = "milestone:first_battle",
        },
    },
    {
        id = "summer_event_start_2026",
        sender = "Equipe de Eventos",
        subject = "Evento de verao iniciado",
        body = "Os eventos de verao estao disponiveis. Consulte a Central de Eventos para ver as recompensas.",
        expiresIn = 30 * DAY,
        trigger = {
            type = "schedule",
            notBefore = "2026-08-03",
            notAfter = "2026-08-31",
            dedupeKey = "event:summer_2026:start",
        },
    },
    {
        id = "summer_event_end_2026",
        sender = "Equipe de Eventos",
        subject = "Evento de verao encerrado",
        body = "O evento de verao terminou. Obrigado por participar; novos eventos serao anunciados aqui.",
        expiresIn = 14 * DAY,
        trigger = {
            type = "schedule",
            notBefore = "2026-09-01",
            dedupeKey = "event:summer_2026:end",
        },
    },
}
