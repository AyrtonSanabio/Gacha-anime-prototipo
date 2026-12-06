# Aplicação dos pilotos no cliente

Os seis PNGs fornecidos pelo usuário foram inspecionados integralmente. Painel,
moeda, mochila e cenário recebem cópias idênticas em `cliente/res/hud/pilotos_v1`.
A prancha é referência de estilo, e a coleção é referência de composição; essas
duas imagens não viram uma tela achatada ou um atlas recortado.

O manifesto [PILOTOS_IMPORTADOS_V1.json](PILOTOS_IMPORTADOS_V1.json) registra origem,
medidas, alfa e SHA256 de cada entrada. A prancha permanece em 1672 x 941; os
demais arquivos correspondem às medidas dos prompts. A transparência foi
conferida no painel, na moeda e na mochila. Nenhum pixel foi reprocessado.

As margens externas transparentes são compensadas por retângulos de textura na
engine. O painel usa a sobrecarga Cocos 3.5 `file, rect, capInsets`, com escala
uniforme dos cantos e centro redimensionável. Isso permite testar o painel
horizontal em áreas maiores sem esticar seus cantos.

## Importação local e reversão

Os PNGs seguem a convenção do repositório e ficam no acervo/local de runtime,
fora do versionamento de código. Para restaurar a importação em outra cópia com
o pacote de arte disponível:

```powershell
python tools/import_pilot_ui.py --source A:\Projetos\gacha-materiais\PACOTE_UI_IA_2026-12-05_V1\outputs\00_pilotos
```

Desativar `enabled` em `app/ui/PilotThemeConfig.lua` restaura o tema anterior sem
editar save, apagar PNGs ou alterar os arquivos originais. Onde os novos assets
não estiverem disponíveis, o adaptador mantém os assets anteriores.

## Estado de revisão

Aplicação para avaliação no jogo, autorizada pelo usuário. O aceite artístico
dos novos componentes continua com o usuário. Não iniciar o lote seguinte ou
marcar todas as referências como aprovadas automaticamente.
