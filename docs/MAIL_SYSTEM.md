# Sistema de correio

## Responsabilidades

- `app/logic/Mailbox.lua`: modelo, migracao e operacoes puras da caixa.
- `app/services/MailService.lua`: persistencia e credito seguro de anexos.
- `app/mail_templates_data.lua`: conteudo e gatilhos configuraveis.
- `app/logic/MailTriggers.lua`: transforma gatilhos em mensagens, com deduplicacao.
- `app/views/MailScene.lua`: apresentacao; nao calcula regras nem credita recursos.

## Mensagem persistida

Cada mensagem possui `id`, `sender`, `subject`, `body`, `date`, `attachments`,
`state` e `expiresAt`. Os estados validos sao `unread`, `read`, `archived` e
`trash`. O save do formato antigo (`mail.claimed`) e convertido uma unica vez,
preservando os anexos ja resgatados.

## Gatilhos

Os tipos aceitos no arquivo de dados sao:

- `once`: aviso entregue uma unica vez por conta.
- `schedule`: entregue ao entrar na janela `notBefore`/`notAfter`.
- `milestone`: observa um valor persistente por `path` e `atLeast`.
- `event`: disparado explicitamente por um sistema, como o login diario.

Todo gatilho deve ter `dedupeKey`. Eventos recorrentes acrescentam uma chave da
ocorrencia, como a data do login, para permitir uma mensagem por ciclo sem criar
duplicatas.

Para cadastrar um novo evento programado, adicione outra entrada em
`app/mail_templates_data.lua`. Nenhuma alteracao na `MailScene` e necessaria.

## Expiracao

Mensagens expiradas sao removidas no boot, antes de salvar e ao consultar a
caixa. A lixeira pode ser esvaziada manualmente; uma caixa legitimamente vazia
nao e repopulada pela migracao.
