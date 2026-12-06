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

## Preparacao executada em 06/12/2026

- GitHub autorizado com escopo workflow; helper restrito a este repositorio.
- Mac remoto confirmado: macOS 15, Xcode 16.4 e SDK iOS 18.5.
- Motor Cocos 3.5 original e bindings Lua compilados para arm64 no run
  https://github.com/AyrtonSanabio/Gacha-anime-prototipo/actions/runs/47642412287.
- A unica incompatibilidade encontrada nessa etapa foi system() no antigo
  AssetsManager. A copia iOS usa FileUtils::removeDirectory; o motor Windows
  local nao foi alterado.
- Aplicativo nativo implementado com importador ZIP, verificacao SHA256 e CRC,
  diretorio de trabalho isolado e troca dos recursos preservando os saves.
- Validacao local: 348 arquivos Lua, 87 grupos do jogo e 7 testes mobile.
- Criptografia CMS AES-256/RSA e recuperacao local verificadas com um pacote
  sintetico. Isso nao constitui teste do aplicativo real.

O aplicativo completo compilou com sucesso no run
https://github.com/AyrtonSanabio/Gacha-anime-prototipo/actions/runs/47645536431
(revisao 3ee6dd7). O artefato criptografado foi baixado e recuperado neste
computador. IPA real disponivel em
`A:\Projetos\gacha-materiais\IOS_TESTE_PESSOAL\GachaTeste.ipa`.

Validacao do arquivo real: ZIP/CRC integro, Mach-O arm64 para iPhoneOS (nao
simulador), destino minimo iOS 15.0, todos os 343 Lua versionados presentes e compartilhamento
de arquivos habilitado. Ainda falta assinatura pessoal, instalacao e teste no
aparelho. Em 06/12/2026, apos conectar o cabo, o Windows reconheceu Apple iPhone,
Apple Mobile Device USB Device e USB Composite Device, todos OK e codigo zero.
Essa deteccao confirma o USB; ainda nao comprova pareamento ou instalacao.
O modelo e a versao do iOS ainda precisam ser confirmados.

O servico Apple Mobile Device Service ainda nao esta instalado. Uma tentativa
de registrar somente o executavel extraido nao iniciou o servico (timeout 1053).
O servico temporario e os valores de registro criados nessa tentativa foram
removidos; os binarios continuam no A:. Falta concluir a configuracao oficial
dos componentes Apple antes de instalar pelo AltServer.

## Arquivos locais

No acervo irmao do repositorio, `gacha-materiais/IOS_TESTE_PESSOAL`:

- `GachaResources.zip`: 4.217 recursos originais, 953 MiB compactados e 983,4 MiB
  descompactados; sem saves. Nao enviar ao GitHub publico.
- `privado/artifact-private.pem`: chave para recuperar o IPA do workflow.
  Somente o certificado publico `mobile/ios/artifact-recipient.pem` esta no Git.
- `GachaTeste.ipa`: aplicativo real compilado e recuperado localmente.

As ferramentas baixadas foram colocadas no disco A: GitHub CLI em
`A:\Tools\gh-ios`; AltServer 1.8.04 extraido em `A:\Tools\AltServer\portable`;
instaladores oficiais de iTunes e iCloud em `A:\Tools\Apple-iOS`, com assinatura
Apple validada. Os componentes Apple foram extraidos administrativamente no A:,
sem instalar os servicos/drivers. A pasta para selecionar no AltServer, caso ele
solicite os componentes Apple, e:
`A:\Tools\Apple-iOS\cloud32\Common Files\Apple`.

## Repetir a compilacao

1. Disparar `.github/workflows/ios-build.yml` no GitHub Actions.
2. Baixar o artefato `gacha-ios-pessoal-criptografado` para uma pasta local.
3. Recuperar o aplicativo neste computador:

```
python tools/mobile/artifact.py decrypt --encrypted CAMINHO/GachaTeste.ipa.cms
```

O helper confere o SHA256 do download, descriptografa com a chave local e valida
o ZIP, o executavel Mach-O arm64 e a presenca de src/main.lua. O IPA e gerado sem
assinatura Apple: AltStore devera assina-lo para a conta pessoal na instalacao.

Para atualizar somente as artes locais:

```
python tools/mobile/resource_pack.py
```

No iPhone, o aplicativo oferece "Importar recursos do jogo" pelo app Arquivos.
Tambem aceita o ZIP em sua pasta Documentos via compartilhamento de arquivos.
A importacao instala as artes em Documentos/res, separada dos saves.

## Etapa que depende do aparelho

Conectar o iPhone desbloqueado ao Windows por USB e autorizar "Confiar".
Seguir a instalacao pessoal do AltStore, usando a conta Apple somente nas
janelas oficiais da ferramenta. No iOS 16 ou posterior, habilitar Modo de
Desenvolvedor quando solicitado. O fluxo gratuito exige renovacao periodica
da assinatura. Nenhuma credencial Apple e pedida por estes scripts.

Referencias: [instalacao Windows](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows),
[renovacao pessoal](https://faq.altstore.io/altstore-classic/your-altstore),
[runner publico](https://docs.github.com/en/actions/concepts/billing-and-usage).
