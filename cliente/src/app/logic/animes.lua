-- animes.lua -- registro dos animes do jogo (é DADO, não código: pra adicionar
-- um anime novo, acrescenta uma linha aqui e roda tools/import_cast.py com a
-- pasta de arte dele; nenhuma tela precisa mudar).
--
-- idBase separa as faixas de id por anime pros saves nunca colidirem:
-- One Piece mantém os ids 1..N originais (compatível com os saves existentes);
-- os próximos animes ganham faixas de milhar próprias.
--
-- Estrutura montada em 2026-07-10 a pedido do usuário -- a ARTE de
-- Naruto/Dragon Ball/Jujutsu Kaisen será fornecida por ele depois; enquanto o
-- roster_<slug>.lua de um anime não existir, o agregador simplesmente o ignora.
return {
    { name = "One Piece",      slug = "one_piece",      idBase = 0,     rosterModule = "app.logic.roster_one_piece_extracted" },
    { name = "Naruto",         slug = "naruto",         idBase = 1000,  rosterModule = "app.logic.roster_curated_skins" },
    { name = "Dragon Ball",    slug = "dragon_ball",    idBase = 2000,  rosterModule = "app.logic.roster_curated_skins" },
    { name = "Jujutsu Kaisen", slug = "jujutsu_kaisen", idBase = 3000,  rosterModule = "app.logic.roster_curated_skins" },
}
