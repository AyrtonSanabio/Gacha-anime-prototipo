# Pipeline de ícones de habilidade

O jogo deriva cada arquivo sem tabela manual:

`cliente/res/hud/skills/<characterId>_<slot>.png`

Slots válidos: `basic`, `charged`, `ultimate`, `passive`.

Enquanto um arquivo ainda não existe, `CharacterDetailScene` usa o ícone
genérico correspondente e continua funcional. A arte final deve ser quadrada,
sem texto, legível em 34 px e manter o personagem/efeito centralizado.

## Prompt-base

> Square skill icon for a colorful anime gacha game UI. Depict exactly the
> supplied character performing **{SKILL_NAME}**: {SKILL_DESCRIPTION}. Tight
> action crop, one readable silhouette, strong black outline, high contrast,
> clean impact lighting, no words, no letters, no numbers, no logo, no border.
> Preserve the reference character's face, proportions, costume, colors and
> equipment exactly. 1024x1024 source image, designed to remain readable at
> 34x34 pixels.

Depois de aprovada, a imagem é recortada para 1:1 e salva com o nome derivado.
