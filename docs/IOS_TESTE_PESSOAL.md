# Teste pessoal no iPhone

Objetivo autorizado em 06/12/2026: compilar o prototipo em um Mac gratuito na
nuvem e preparar instalacao pessoal pelo Windows, sem TestFlight e sem publicar
o jogo. O repositorio publico permite testar o runner macOS padrao do GitHub
Actions sem criar conta no Codemagic ou habilitar cobranca.

## Sequencia

1. Validar acesso ao Mac e SDK iOS no workflow `iOS - teste pessoal`.
2. Compilar o motor original em uma copia isolada e ajustar incompatibilidades
   com Xcode atual. O motor e o executavel Windows existentes ficam intactos.
3. Montar o aplicativo arm64 sem assinatura para posterior assinatura pessoal.
4. Criptografar qualquer pacote de aplicativo antes de armazena-lo como artefato
   do workflow publico. A chave privada permanece somente no computador local.
5. Instalar pelo AltServer/AltStore Classic, com conta Apple pessoal e renovacao
   da assinatura conforme os limites da conta gratuita.

## Recursos e privacidade

As imagens, sons e binarios estao fora do Git. Aproximadamente 984 MiB de
recursos locais nao devem ser adicionados a este repositorio publico. A
preparacao do pacote local e sua importacao no iPhone serao etapas separadas da
compilacao do motor. Saves e dados do jogador nao fazem parte desse pacote.

## Estado

Preparacao iniciada. O primeiro workflow apenas confere o ambiente macOS/Xcode.
Nao existe ainda um IPA gerado nem teste em aparelho. Compilar no Windows nao
comprova compatibilidade com iOS. O modelo do iPhone e a versao do iOS foram
solicitados ao usuario para ajustar o destino de compatibilidade.
