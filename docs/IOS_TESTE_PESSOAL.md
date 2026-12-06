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

O servico Apple Mobile Device Service foi instalado pelo MSI oficial, com os
binarios em `A:\Tools\Apple-iOS\installed\MobileDevice64`, e esta em execucao.
Foi selecionado somente AppleMobileDeviceSupport, sem SyncServices/MS_CRT,
com pastas de programa e cache do instalador direcionadas ao A:.
Antes disso, registrar manualmente apenas o executavel extraido havia falhado;
essa tentativa provisoria foi revertida antes de usar o instalador oficial.

Consulta real ao usbmux/lockdownd confirmou um aparelho USB, ProductType
`iPhone12,1` e iOS `26.6.1`. Nenhum numero de serie ou identificador do aparelho
foi gravado nos documentos. Consulta posterior confirmou registro de confianca
e pareamento neste PC. Uma consulta inicial indicou que os aplicativos ainda
nao estavam instalados. Consulta posterior ao installation_proxy confirmou
AltStore 2.3.3 instalado. O estado ocioso do AltServer apos concluir nao significa
falha na autenticacao. Nao repetir Install AltStore quando ele ja estiver instalado.
Somente os nomes dos aplicativos de interesse foram registrados no resultado.

O servidor tools/mobile/share_ios.py foi iniciado na rede local, com pagina e QR
abertos no navegador. Compartilha exclusivamente GachaTeste.ipa e GachaResources.zip.
Rotas de chave privada e travessia de diretorio retornaram 404 no teste real.
O log confirmou envio completo do IPA; a instalacao do jogo ainda nao foi confirmada.
Estado local em tmp/mobile-ios/share/state.json e log em
tmp/mobile-ios/share-server.log. Regra temporaria: Gacha-iPhone-Local-8768,
somente rede privada/local. Encerrar servidor e remover a regra ao concluir.

O iPhone exibiu restricao de confianca no desenvolvedor ao abrir o aplicativo.
Autorizar em Ajustes > Geral > VPN e Gerenciamento de Dispositivo > desenvolvedor
da conta pessoal > Confiar/Permitir. Depois abrir AltStore novamente. Essa etapa
exige confirmacao no aparelho; nao se resolve repetindo o login no Windows.

## Conectividade do AltStore com o PC

Apos ativar Modo de Desenvolvedor, o iPhone informou "AltServer could not be
found" ao instalar o jogo. AltServer e Bonjour estavam ativos, mas as regras
do Bonjour permitiam somente o perfil Public; a interface Ethernet 3 usa Private.

Foi criada a regra Gacha-Bonjour-Private-Discovery: entrada UDP 5353 para o
executavel Bonjour ja instalado, somente LocalSubnet, interface Ethernet 3 e
perfil Private. As regras anteriores e os adaptadores VPN foram preservados.
AltServer foi reiniciado sem abrir outra janela de login. O listener TCP voltou
e uma consulta mDNS _altserver._tcp.local pela interface 10.0.0.41 recebeu resposta.
Esse teste confirma o anuncio no PC; ainda falta repetir a instalacao no iPhone.

Ao encerrar os testes, a regra adicionada pode ser removida com
`Remove-NetFirewallRule -Name Gacha-Bonjour-Private-Discovery`.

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
Apple validada. O suporte de dispositivos foi instalado oficialmente no A:;
os componentes de autenticacao foram extraidos administrativamente. A pasta
para selecionar no AltServer, caso ele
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

## Diagnostico da tela preta - 06/12/2026

A auditoria de recursos esta em IOS_AUDITORIA_RECURSOS_2026-12-06.md. Os 4.217
arquivos do pacote correspondem ao acervo atual; 190 PNGs foram lidos do proprio
iPhone e conferidos por SHA256. Isso nao confirma a renderizacao do jogo.

Foram corrigidas duas formas de ocultar falhas de inicializacao: main.lua agora
protege tambem config/framework/fontes e propaga o erro ao bootstrap nativo;
MyApp deixa de retornar silenciosamente quando a propria MainScene falha.
Runtimes antigos tentam mostrar uma cena de erro, e o atual mostra erro nativo.
Quatro testes de boot passaram, incluindo falhas injetadas antes do framework
e na primeira cena. A validacao geral passou: 348 Lua e 87 grupos de logica.
Esses testes nao substituem a abertura real no iPhone.

O build 2, versao 0.1.1, carrega main.lua do proprio instalador para que a entrada
temporaria em Documents/src nao esconda atualizacoes. Essa entrada temporaria
continua no aparelho ate poder ser removida com seguranca pelo diagnostico USB.
Nao apagar Documents/res nem os saves. O run 47661397852 concluiu a compilacao
com sucesso. O IPA foi recuperado e validado no acervo: 0.1.1, build 2, 343 scripts
Lua, 4.353.519 bytes. main.lua corresponde ao codigo corrigido. Uma transferencia
de verificacao feita pelo proprio PC confirmou que o servidor local entrega
esse novo IPA por SHA256; isso nao representa instalacao no telefone.

O depurador pymobiledevice3 11.70.0 esta em A:\Tools\ios-debug, com ambiente,
cache e temporarios no A:. O wrapper pmd3.py direciona o estado para essa pasta.
tools/mobile/launch_ios_debug.py usa somente o bundle do Gacha instalado, permite
tunel em userspace e reabre o app capturando a saida; nao pede credenciais Apple.
Nenhum DDI foi montado nem o app relancado por essa ferramenta: o iPhone deixou
de aparecer no usbmux e depois no PnP do Windows. O servico Apple esta ativo.
A causa original da falha e a correcao visual continuam pendentes do aparelho
reconectado e desbloqueado; nao afirmar que o jogo ja foi consertado no telefone.
