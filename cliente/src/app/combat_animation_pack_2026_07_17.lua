-- GERADO 2026-07-21 — animacoes ChatGPT-first do pacote 2026-07-17.
-- Registra 26 personagens (DB, JJK, Naruto + OP parcial) em combat_animation.
-- Aplicado por combat_animation.lua via require(...).apply(M, characterAnimation).
local M = {}

-- {id, style, splitY, r, g, b, basic?, charged?, ultimate?, slug}
local PACK = {
  { id=20002, style="caster", splitY=275, color={255,130,60}, slug="20002_portgas_d_ace_verao", basic=true, charged=true, ultimate=true },
  { id=20004, style="sword", splitY=270, color={180,190,210}, slug="20004_brook_cavaleiro", basic=true, charged=true, ultimate=true },
  { id=20006, style="caster", splitY=278, color={180,190,255}, slug="20006_brook_sans", basic=true, charged=true, ultimate=true },
  { id=20007, style="caster", splitY=278, color={180,190,255}, slug="20007_buggy_grimm", basic=true, charged=true, ultimate=true },
  { id=20008, style="caster", splitY=278, color={180,190,255}, slug="20008_buggy_trobio", basic=true, charged=true, ultimate=true },
  { id=20009, style="caster", splitY=278, color={180,190,255}, slug="20009_buggy_trobio_2", basic=true, charged=true, ultimate=true },
  { id=20011, style="caster", splitY=278, color={180,190,255}, slug="20011_crocodile_mafioso", basic=true, charged=true, ultimate=true },
  { id=20012, style="caster", splitY=278, color={180,190,255}, slug="20012_crocodile_mafioso_2", basic=true, charged=true, ultimate=true },
  { id=20013, style="caster", splitY=278, color={180,190,255}, slug="20013_donquixote_doflamingo_mafia", basic=true, charged=true, ultimate=true },
  { id=20014, style="caster", splitY=278, color={180,190,255}, slug="20014_donquixote_doflamingo_trobio", basic=true, charged=true, ultimate=true },
  { id=20015, style="caster", splitY=278, color={180,190,255}, slug="20015_donquixote_doflamingo_trobio", basic=true, charged=true, ultimate=true },
  { id=20016, style="caster", splitY=278, color={180,190,255}, slug="20016_donquixote_doflamingo_cantor", basic=true, charged=true, ultimate=true },
  { id=20017, style="caster", splitY=278, color={180,190,255}, slug="20017_franky_natal", basic=true, charged=true, ultimate=true },
  { id=20018, style="caster", splitY=275, color={120,180,255}, slug="20018_gohan_original", basic=true, charged=true, ultimate=true },
  { id=20020, style="caster", splitY=275, color={255,220,90}, slug="20020_gohan_ssj_2", basic=true, charged=true, ultimate=true },
  { id=20023, style="caster", splitY=280, color={120,150,255}, slug="20023_satoru_gojo_mafia", basic=true, charged=true, ultimate=true },
  { id=20024, style="melee", splitY=278, color={120,150,255}, slug="20024_satoru_gojo_muay_thai", basic=true, charged=true, ultimate=true },
  { id=20025, style="caster", splitY=280, color={130,190,255}, slug="20025_satoru_gojo_onsen", basic=true, charged=true, ultimate=true },
  { id=20029, style="caster", splitY=275, color={255,215,80}, slug="20029_goku_ssj", basic=true, charged=true, ultimate=true },
  { id=20030, style="caster", splitY=275, color={180,230,255}, slug="20030_goku_instinto_superior", basic=true, charged=true, ultimate=true },
  { id=20031, style="caster", splitY=278, color={180,190,255}, slug="20031_boa_hancock_maga_batalha", basic=true, charged=true, ultimate=true },
  { id=20032, style="melee", splitY=278, color={150,220,255}, slug="20032_hinata_hyuga_patins_gelo", basic=true, charged=true, ultimate=true },
  { id=20033, style="melee", splitY=278, color={200,160,255}, slug="20033_hinata_hyuga_rainha_xadrez", basic=true, charged=true, ultimate=true },
  { id=20034, style="caster", splitY=280, color={180,255,170}, slug="20034_ino_yamanaka_pascoa", basic=true, charged=true, ultimate=true },
  { id=20035, style="assassin", splitY=270, color={220,90,90}, slug="20035_itachi_uchiha_anbu", basic=true, charged=true, ultimate=true },
  { id=20037, style="caster", splitY=278, color={180,190,255}, slug="20037_borsalino_kizaru_ace", basic=true, charged=true, ultimate=true },
  { id=20039, style="caster", splitY=278, color={180,190,255}, slug="20039_monkey_d_luffy_angelical", basic=true, charged=true, ultimate=true },
  { id=20040, style="caster", splitY=278, color={180,190,255}, slug="20040_monkey_d_luffy_angry", basic=true, charged=true, ultimate=true },
  { id=20041, style="caster", splitY=278, color={180,190,255}, slug="20041_monkey_d_luffy_ano_novo_chines", basic=true, charged=true, ultimate=true },
  { id=20044, style="caster", splitY=278, color={180,190,255}, slug="20044_monkey_d_luffy_box", basic=true, charged=true, ultimate=true },
  { id=20049, style="caster", splitY=278, color={180,190,255}, slug="20049_monkey_d_luffy_egghead", basic=true, charged=true, ultimate=true },
  { id=20050, style="caster", splitY=278, color={180,190,255}, slug="20050_monkey_d_luffy_elbaf", basic=true, charged=true, ultimate=true },
  { id=20052, style="caster", splitY=278, color={180,190,255}, slug="20052_monkey_d_luffy_futebol", basic=true, charged=true, ultimate=true },
  { id=20055, style="caster", splitY=278, color={180,190,255}, slug="20055_monkey_d_luffy_miau", basic=true, charged=true, ultimate=true },
  { id=20056, style="caster", splitY=278, color={180,190,255}, slug="20056_monkey_d_luffy_molhado", basic=true, charged=true, ultimate=true },
  { id=20057, style="caster", splitY=278, color={180,190,255}, slug="20057_monkey_d_luffy_monge", basic=true, charged=true, ultimate=true },
  { id=20066, style="caster", splitY=278, color={180,190,255}, slug="20066_monkey_d_luffy_oriental", basic=true, charged=true, ultimate=true },
  { id=20067, style="caster", splitY=278, color={180,190,255}, slug="20067_monkey_d_luffy_parkour", basic=true, charged=true, ultimate=true },
  { id=20068, style="caster", splitY=278, color={180,190,255}, slug="20068_monkey_d_luffy_praia", basic=true, charged=true, ultimate=true },
  { id=20075, style="caster", splitY=278, color={180,190,255}, slug="20075_monkey_d_luffy_volei", basic=true, charged=true, ultimate=true },
  { id=20077, style="caster", splitY=278, color={180,190,255}, slug="20077_dracule_mihawk_cavaleiro", basic=true, charged=true, ultimate=true },
  { id=20078, style="caster", splitY=278, color={180,190,255}, slug="20078_nami_alice", basic=true, charged=true, ultimate=true },
  { id=20079, style="caster", splitY=278, color={180,190,255}, slug="20079_nami_bruxa", basic=true, charged=true, ultimate=true },
  { id=20080, style="caster", splitY=278, color={180,190,255}, slug="20080_nami_cantora", basic=true, charged=true, ultimate=true },
  { id=20081, style="caster", splitY=278, color={180,190,255}, slug="20081_nami_devil", basic=true, charged=true, ultimate=true },
  { id=20083, style="caster", splitY=278, color={180,190,255}, slug="20083_nami_halloween", basic=true, charged=true, ultimate=true },
  { id=20085, style="caster", splitY=278, color={180,190,255}, slug="20085_nami_hora_do_cha", basic=true, charged=true, ultimate=true },
  { id=20088, style="caster", splitY=278, color={180,190,255}, slug="20088_nami_praia", basic=true, charged=true, ultimate=true },
  { id=20089, style="caster", splitY=278, color={180,190,255}, slug="20089_nami_professora", basic=true, charged=true, ultimate=true },
  { id=20090, style="caster", splitY=278, color={180,190,255}, slug="20090_nami_verao", basic=true, charged=true, ultimate=true },
  { id=20094, style="caster", splitY=275, color={255,180,80}, slug="20094_naruto_uzumaki_doceria", basic=true, charged=true, ultimate=true },
  { id=20095, style="caster", splitY=275, color={255,170,60}, slug="20095_naruto_uzumaki_forma_padrao", basic=true, charged=true, ultimate=true },
  { id=20099, style="caster", splitY=275, color={110,190,255}, slug="20099_naruto_uzumaki_praia", basic=true, charged=true, ultimate=true },
  { id=20100, style="caster", splitY=275, color={255,200,90}, slug="20100_naruto_uzumaki_seis_caminhos", basic=true, charged=true, ultimate=true },
  { id=20102, style="caster", splitY=280, color={150,220,120}, slug="20102_orochimaru_magico", basic=true, charged=true, ultimate=true },
  { id=20105, style="caster", splitY=278, color={180,190,255}, slug="20105_sabo_boxe", basic=true, charged=true, ultimate=true },
  { id=20106, style="caster", splitY=278, color={180,190,255}, slug="20106_sabo_futebol", basic=true, charged=true, ultimate=true },
  { id=20107, style="caster", splitY=278, color={180,190,255}, slug="20107_sabo_realeza", basic=true, charged=true, ultimate=true },
  { id=20108, style="caster", splitY=278, color={180,190,255}, slug="20108_sabo_valentine", basic=true, charged=true, ultimate=true },
  { id=20109, style="melee", splitY=278, color={255,150,180}, slug="20109_sakura_haruno_praia", basic=true, charged=true, ultimate=true },
  { id=20112, style="melee", splitY=275, color={150,110,255}, slug="20112_sasuke_uchiha_muay_thai", basic=true, charged=true, ultimate=true },
  { id=20113, style="sword", splitY=270, color={120,160,255}, slug="20113_sasuke_uchiha_praia", basic=true, charged=true, ultimate=true },
  { id=20115, style="sword", splitY=270, color={130,110,255}, slug="20115_sasuke_uchiha_the_last", basic=true, charged=true, ultimate=true },
  { id=20116, style="sword", splitY=270, color={230,110,150}, slug="20116_sasuke_uchiha_valentine", basic=true, charged=true, ultimate=true },
  { id=20117, style="sword", splitY=270, color={230,80,70}, slug="20117_ryomen_sukuna_original", basic=true, charged=true, ultimate=true },
  { id=20123, style="caster", splitY=275, color={90,170,255}, slug="20123_vegeta_ssj_blue", basic=true, charged=true, ultimate=true },
  { id=20124, style="sword", splitY=270, color={255,214,92}, slug="20124_roronoa_zoro_ano_novo", basic=true, charged=true, ultimate=true },
  { id=20125, style="sword", splitY=270, color={255,214,92}, slug="20125_roronoa_zoro_carnaval", basic=true, charged=true, ultimate=true },
  { id=20126, style="sword", splitY=270, color={180,70,90}, slug="20126_roronoa_zoro_cavaleiro_sombrio", basic=true, charged=true, ultimate=true },
  { id=20127, style="sword", splitY=270, color={150,150,150}, slug="20127_roronoa_zoro_gutts", basic=true, charged=true, ultimate=true },
  { id=20128, style="sword", splitY=270, color={255,100,80}, slug="20128_roronoa_zoro_natal", basic=true, charged=true, ultimate=true },
  { id=20130, style="caster", splitY=278, color={180,190,255}, slug="20130_barba_branca_guardiao", basic=true, charged=true, ultimate=true },
  { id=20131, style="caster", splitY=280, color={150,110,255}, slug="20131_satoru_gojo_batalha", basic=true, charged=true, ultimate=true },
  { id=20132, style="caster", splitY=278, color={180,190,255}, slug="20132_kaido_armadura_camadas", basic=true, charged=true, ultimate=true },
  { id=20133, style="sword", splitY=270, color={80,220,150}, slug="20133_roronoa_zoro_asura_manga", basic=true, charged=true, ultimate=true },
  { id=20134, style="sword", splitY=270, color={90,170,255}, slug="20134_roronoa_zoro_capa_negra", basic=true, charged=true, ultimate=true },
  { id=20136, style="sword", splitY=270, color={120,180,255}, slug="20136_roronoa_zoro_ronin_negro", basic=true, charged=true, ultimate=true },
}

function M.apply(A, characterAnimation)
  for _, e in ipairs(PACK) do
    A.PROFILES[e.id] = { style = e.style, splitY = e.splitY, color = e.color }
    if e.basic then
      A.CHARACTER_ANIMATIONS[e.id] =
        characterAnimation(e.slug .. "_basic", e.slug .. "/atk_basico")
    end
    local variants = {}
    if e.charged then
      variants.charged = characterAnimation(e.slug .. "_charged", e.slug .. "/atk_carregado")
    end
    if e.ultimate then
      variants.ultimate = characterAnimation(e.slug .. "_ultimate", e.slug .. "/ultimate")
    end
    if next(variants) then A.CHARACTER_ANIMATION_VARIANTS[e.id] = variants end
  end
end

return M
