-- GERADO por tools/build_character_rig.py -- NAO EDITAR A MAO: a proxima
-- execucao da ferramenta descarta qualquer alteracao feita aqui.
-- Rigs de recorte da HUD principal (protótipo 2026-07-23).
--
-- A arte de um personagem é cortada em faixas horizontais ENCADEADAS: cada faixa
-- é filha da de baixo e gira em torno da própria base, então a rotação se acumula
-- pela cadeia igual a um esqueleto. O engine interpola a cada frame de render, e
-- é daí que vem a fluidez -- não de ter mais quadros. Trocar bitmap sempre dá
-- corte seco; girar 1° por quadro de render, não.
--
-- O corte usa borda de cima suavizada e borda de baixo sólida estendida além do
-- pivô: a sobreposição generosa faz a faixa cair sempre sobre conteúdo idêntico
-- da faixa de trás, então rotação pequena NÃO abre buraco e a v1 dispensa
-- inpainting. Empilhar as 6 camadas reproduz a original (erro de cor 0.16/255).
--
-- px/py = pivô em coordenadas do PNG (py medido a partir do TOPO).
-- gain   = quanto a faixa gira, multiplicando o balanço global. A CABEÇA é
--          negativa de propósito: cabeças se estabilizam, então ela contra-gira
--          parte do que veio de baixo. Sem isso o corpo vira um chicote.
-- lag    = atraso de fase (fração do período). O movimento viaja do chão p/ cima.
--
-- Ordem do vetor = ordem de desenho (primeiro = mais atrás).
return {
    -- w/h vem do recorte ROBUSTO. O bbox ingenuo daria 557 de largura por causa
    -- de uma linha de 1 px perdida na borda de baixo da arte; como plantHudRig
    -- divide maxWidth por essa largura, a Nami renderizava a ~63% do tamanho.
    [20088] = {
        slug = "20088_nami_praia", w = 353, h = 553,
        bands = {
            { name = "shin",  px = 176.5, py = 564.1, gain =  0.00, lag = 0.00 },
            { name = "thigh", px = 176.5, py = 406.5, gain =  0.25, lag = 0.10 },
            { name = "hip",   px = 176.5, py = 301.4, gain =  0.45, lag = 0.20 },
            { name = "waist", px = 176.5, py = 240.6, gain =  0.70, lag = 0.32 },
            { name = "chest", px = 176.5, py = 179.7, gain =  0.90, lag = 0.44 },
            { name = "head",  px = 176.5, py = 105.1, gain = -0.55, lag = 0.56 },
        },
    },

    [20002] = {
        slug = "20002_portgas_d_ace_verao", w = 236, h = 557,
        bands = {
            { name = "shin",   px =  118.0, py =  568.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  118.0, py =  409.4, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  118.0, py =  303.6, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  118.0, py =  242.3, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  118.0, py =  181.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  118.0, py =  105.8, gain = -0.55, lag = 0.56 },
        },
    },
    [20006] = {
        slug = "20006_brook_sans", w = 145, h = 535,
        bands = {
            { name = "shin",   px =   72.5, py =  545.7, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   72.5, py =  393.2, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   72.5, py =  291.6, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   72.5, py =  232.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   72.5, py =  173.9, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   72.5, py =  101.7, gain = -0.55, lag = 0.56 },
        },
    },
    [20007] = {
        slug = "20007_buggy_grimm", w = 217, h = 559,
        bands = {
            { name = "shin",   px =  108.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  108.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  108.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  108.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  108.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  108.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20008] = {
        slug = "20008_buggy_trobio", w = 358, h = 553,
        bands = {
            { name = "shin",   px =  179.0, py =  564.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  179.0, py =  406.5, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  179.0, py =  301.4, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  179.0, py =  240.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  179.0, py =  179.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  179.0, py =  105.1, gain = -0.55, lag = 0.56 },
        },
    },
    [20009] = {
        slug = "20009_buggy_trobio_2", w = 380, h = 560,
        bands = {
            { name = "shin",   px =  190.0, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  190.0, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  190.0, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  190.0, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  190.0, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  190.0, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20011] = {
        slug = "20011_crocodile_mafioso", w = 189, h = 559,
        bands = {
            { name = "shin",   px =   94.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   94.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   94.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   94.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   94.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   94.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20012] = {
        slug = "20012_crocodile_mafioso_2", w = 269, h = 541,
        bands = {
            { name = "shin",   px =  134.5, py =  551.8, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  134.5, py =  397.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  134.5, py =  294.8, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  134.5, py =  235.3, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  134.5, py =  175.8, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  134.5, py =  102.8, gain = -0.55, lag = 0.56 },
        },
    },
    [20013] = {
        slug = "20013_donquixote_doflamingo_mafia", w = 217, h = 559,
        bands = {
            { name = "shin",   px =  108.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  108.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  108.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  108.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  108.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  108.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20015] = {
        slug = "20015_donquixote_doflamingo_trobio", w = 342, h = 527,
        bands = {
            { name = "shin",   px =  171.0, py =  537.5, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  171.0, py =  387.3, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  171.0, py =  287.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  171.0, py =  229.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  171.0, py =  171.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  171.0, py =  100.1, gain = -0.55, lag = 0.56 },
        },
    },
    [20016] = {
        slug = "20016_donquixote_doflamingo_cantor", w = 257, h = 517,
        bands = {
            { name = "shin",   px =  128.5, py =  527.3, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  128.5, py =  380.0, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  128.5, py =  281.8, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  128.5, py =  224.9, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  128.5, py =  168.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  128.5, py =   98.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20017] = {
        slug = "20017_franky_natal", w = 412, h = 472,
        bands = {
            { name = "shin",   px =  206.0, py =  481.4, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  206.0, py =  346.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  206.0, py =  257.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  206.0, py =  205.3, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  206.0, py =  153.4, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  206.0, py =   89.7, gain = -0.55, lag = 0.56 },
        },
    },
    [20018] = {
        slug = "20018_gohan_original", w = 168, h = 550,
        bands = {
            { name = "shin",   px =   84.0, py =  561.0, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   84.0, py =  404.2, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   84.0, py =  299.8, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   84.0, py =  239.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   84.0, py =  178.8, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   84.0, py =  104.5, gain = -0.55, lag = 0.56 },
        },
    },
    [20020] = {
        slug = "20020_gohan_ssj_2", w = 191, h = 555,
        bands = {
            { name = "shin",   px =   95.5, py =  566.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   95.5, py =  407.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   95.5, py =  302.5, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   95.5, py =  241.4, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   95.5, py =  180.4, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   95.5, py =  105.5, gain = -0.55, lag = 0.56 },
        },
    },
    [20023] = {
        slug = "20023_satoru_gojo_mafia", w = 272, h = 558,
        bands = {
            { name = "shin",   px =  136.0, py =  569.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  136.0, py =  410.1, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  136.0, py =  304.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  136.0, py =  242.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  136.0, py =  181.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  136.0, py =  106.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20024] = {
        slug = "20024_satoru_gojo_muay_thai", w = 280, h = 557,
        bands = {
            { name = "shin",   px =  140.0, py =  568.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  140.0, py =  409.4, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  140.0, py =  303.6, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  140.0, py =  242.3, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  140.0, py =  181.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  140.0, py =  105.8, gain = -0.55, lag = 0.56 },
        },
    },
    [20025] = {
        slug = "20025_satoru_gojo_onsen", w = 244, h = 560,
        bands = {
            { name = "shin",   px =  122.0, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  122.0, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  122.0, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  122.0, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  122.0, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  122.0, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20029] = {
        slug = "20029_goku_ssj", w = 190, h = 548,
        bands = {
            { name = "shin",   px =   95.0, py =  559.0, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   95.0, py =  402.8, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   95.0, py =  298.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   95.0, py =  238.4, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   95.0, py =  178.1, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   95.0, py =  104.1, gain = -0.55, lag = 0.56 },
        },
    },
    [20030] = {
        slug = "20030_goku_instinto_superior", w = 230, h = 559,
        bands = {
            { name = "shin",   px =  115.0, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  115.0, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  115.0, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  115.0, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  115.0, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  115.0, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20031] = {
        slug = "20031_boa_hancock_maga_batalha", w = 443, h = 557,
        bands = {
            { name = "shin",   px =  221.5, py =  568.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  221.5, py =  409.4, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  221.5, py =  303.6, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  221.5, py =  242.3, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  221.5, py =  181.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  221.5, py =  105.8, gain = -0.55, lag = 0.56 },
        },
    },
    [20032] = {
        slug = "20032_hinata_hyuga_patins_gelo", w = 148, h = 558,
        bands = {
            { name = "shin",   px =   74.0, py =  569.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   74.0, py =  410.1, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   74.0, py =  304.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   74.0, py =  242.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   74.0, py =  181.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   74.0, py =  106.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20033] = {
        slug = "20033_hinata_hyuga_rainha_xadrez", w = 265, h = 555,
        bands = {
            { name = "shin",   px =  132.5, py =  566.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  132.5, py =  407.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  132.5, py =  302.5, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  132.5, py =  241.4, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  132.5, py =  180.4, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  132.5, py =  105.5, gain = -0.55, lag = 0.56 },
        },
    },
    [20034] = {
        slug = "20034_ino_yamanaka_pascoa", w = 235, h = 558,
        bands = {
            { name = "shin",   px =  117.5, py =  569.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  117.5, py =  410.1, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  117.5, py =  304.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  117.5, py =  242.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  117.5, py =  181.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  117.5, py =  106.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20037] = {
        slug = "20037_borsalino_kizaru_ace", w = 187, h = 560,
        bands = {
            { name = "shin",   px =   93.5, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   93.5, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   93.5, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   93.5, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   93.5, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   93.5, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20039] = {
        slug = "20039_monkey_d_luffy_angelical", w = 269, h = 560,
        bands = {
            { name = "shin",   px =  134.5, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  134.5, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  134.5, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  134.5, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  134.5, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  134.5, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20040] = {
        slug = "20040_monkey_d_luffy_angry", w = 278, h = 536,
        bands = {
            { name = "shin",   px =  139.0, py =  546.7, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  139.0, py =  394.0, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  139.0, py =  292.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  139.0, py =  233.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  139.0, py =  174.2, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  139.0, py =  101.8, gain = -0.55, lag = 0.56 },
        },
    },
    [20041] = {
        slug = "20041_monkey_d_luffy_ano_novo_chines", w = 290, h = 556,
        bands = {
            { name = "shin",   px =  145.0, py =  567.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  145.0, py =  408.7, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  145.0, py =  303.0, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  145.0, py =  241.9, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  145.0, py =  180.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  145.0, py =  105.6, gain = -0.55, lag = 0.56 },
        },
    },
    [20044] = {
        slug = "20044_monkey_d_luffy_box", w = 305, h = 558,
        bands = {
            { name = "shin",   px =  152.5, py =  569.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  152.5, py =  410.1, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  152.5, py =  304.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  152.5, py =  242.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  152.5, py =  181.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  152.5, py =  106.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20052] = {
        slug = "20052_monkey_d_luffy_futebol", w = 313, h = 559,
        bands = {
            { name = "shin",   px =  156.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  156.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  156.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  156.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  156.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  156.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20055] = {
        slug = "20055_monkey_d_luffy_miau", w = 237, h = 544,
        bands = {
            { name = "shin",   px =  118.5, py =  554.9, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  118.5, py =  399.8, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  118.5, py =  296.5, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  118.5, py =  236.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  118.5, py =  176.8, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  118.5, py =  103.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20057] = {
        slug = "20057_monkey_d_luffy_monge", w = 175, h = 556,
        bands = {
            { name = "shin",   px =   87.5, py =  567.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   87.5, py =  408.7, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   87.5, py =  303.0, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   87.5, py =  241.9, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   87.5, py =  180.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   87.5, py =  105.6, gain = -0.55, lag = 0.56 },
        },
    },
    [20066] = {
        slug = "20066_monkey_d_luffy_oriental", w = 189, h = 559,
        bands = {
            { name = "shin",   px =   94.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   94.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   94.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   94.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   94.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   94.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20067] = {
        slug = "20067_monkey_d_luffy_parkour", w = 259, h = 559,
        bands = {
            { name = "shin",   px =  129.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  129.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  129.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  129.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  129.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  129.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20068] = {
        slug = "20068_monkey_d_luffy_praia", w = 281, h = 554,
        bands = {
            { name = "shin",   px =  140.5, py =  565.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  140.5, py =  407.2, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  140.5, py =  301.9, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  140.5, py =  241.0, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  140.5, py =  180.1, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  140.5, py =  105.3, gain = -0.55, lag = 0.56 },
        },
    },
    [20075] = {
        slug = "20075_monkey_d_luffy_volei", w = 274, h = 546,
        bands = {
            { name = "shin",   px =  137.0, py =  556.9, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  137.0, py =  401.3, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  137.0, py =  297.6, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  137.0, py =  237.5, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  137.0, py =  177.5, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  137.0, py =  103.7, gain = -0.55, lag = 0.56 },
        },
    },
    [20077] = {
        slug = "20077_dracule_mihawk_cavaleiro", w = 287, h = 556,
        bands = {
            { name = "shin",   px =  143.5, py =  567.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  143.5, py =  408.7, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  143.5, py =  303.0, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  143.5, py =  241.9, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  143.5, py =  180.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  143.5, py =  105.6, gain = -0.55, lag = 0.56 },
        },
    },
    [20079] = {
        slug = "20079_nami_bruxa", w = 256, h = 560,
        bands = {
            { name = "shin",   px =  128.0, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  128.0, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  128.0, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  128.0, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  128.0, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  128.0, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20080] = {
        slug = "20080_nami_cantora", w = 264, h = 484,
        bands = {
            { name = "shin",   px =  132.0, py =  493.7, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  132.0, py =  355.7, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  132.0, py =  263.8, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  132.0, py =  210.5, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  132.0, py =  157.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  132.0, py =   92.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20083] = {
        slug = "20083_nami_halloween", w = 410, h = 560,
        bands = {
            { name = "shin",   px =  205.0, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  205.0, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  205.0, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  205.0, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  205.0, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  205.0, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20085] = {
        slug = "20085_nami_hora_do_cha", w = 196, h = 557,
        bands = {
            { name = "shin",   px =   98.0, py =  568.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   98.0, py =  409.4, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   98.0, py =  303.6, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   98.0, py =  242.3, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   98.0, py =  181.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   98.0, py =  105.8, gain = -0.55, lag = 0.56 },
        },
    },
    [20089] = {
        slug = "20089_nami_professora", w = 411, h = 544,
        bands = {
            { name = "shin",   px =  205.5, py =  554.9, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  205.5, py =  399.8, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  205.5, py =  296.5, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  205.5, py =  236.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  205.5, py =  176.8, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  205.5, py =  103.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20090] = {
        slug = "20090_nami_verao", w = 242, h = 558,
        bands = {
            { name = "shin",   px =  121.0, py =  569.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  121.0, py =  410.1, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  121.0, py =  304.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  121.0, py =  242.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  121.0, py =  181.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  121.0, py =  106.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20094] = {
        slug = "20094_naruto_uzumaki_doceria", w = 185, h = 556,
        bands = {
            { name = "shin",   px =   92.5, py =  567.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   92.5, py =  408.7, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   92.5, py =  303.0, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   92.5, py =  241.9, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   92.5, py =  180.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   92.5, py =  105.6, gain = -0.55, lag = 0.56 },
        },
    },
    [20099] = {
        slug = "20099_naruto_uzumaki_praia", w = 312, h = 532,
        bands = {
            { name = "shin",   px =  156.0, py =  542.6, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  156.0, py =  391.0, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  156.0, py =  289.9, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  156.0, py =  231.4, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  156.0, py =  172.9, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  156.0, py =  101.1, gain = -0.55, lag = 0.56 },
        },
    },
    [20100] = {
        slug = "20100_naruto_uzumaki_seis_caminhos", w = 325, h = 560,
        bands = {
            { name = "shin",   px =  162.5, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  162.5, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  162.5, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  162.5, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  162.5, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  162.5, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20102] = {
        slug = "20102_orochimaru_magico", w = 157, h = 559,
        bands = {
            { name = "shin",   px =   78.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   78.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   78.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   78.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   78.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   78.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20105] = {
        slug = "20105_sabo_boxe", w = 318, h = 560,
        bands = {
            { name = "shin",   px =  159.0, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  159.0, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  159.0, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  159.0, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  159.0, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  159.0, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20106] = {
        slug = "20106_sabo_futebol", w = 256, h = 519,
        bands = {
            { name = "shin",   px =  128.0, py =  529.4, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  128.0, py =  381.5, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  128.0, py =  282.9, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  128.0, py =  225.8, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  128.0, py =  168.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  128.0, py =   98.6, gain = -0.55, lag = 0.56 },
        },
    },
    [20108] = {
        slug = "20108_sabo_valentine", w = 289, h = 560,
        bands = {
            { name = "shin",   px =  144.5, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  144.5, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  144.5, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  144.5, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  144.5, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  144.5, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20109] = {
        slug = "20109_sakura_haruno_praia", w = 172, h = 560,
        bands = {
            { name = "shin",   px =   86.0, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   86.0, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   86.0, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   86.0, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   86.0, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   86.0, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20112] = {
        slug = "20112_sasuke_uchiha_muay_thai", w = 244, h = 558,
        bands = {
            { name = "shin",   px =  122.0, py =  569.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  122.0, py =  410.1, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  122.0, py =  304.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  122.0, py =  242.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  122.0, py =  181.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  122.0, py =  106.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20113] = {
        slug = "20113_sasuke_uchiha_praia", w = 277, h = 552,
        bands = {
            { name = "shin",   px =  138.5, py =  563.0, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  138.5, py =  405.7, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  138.5, py =  300.8, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  138.5, py =  240.1, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  138.5, py =  179.4, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  138.5, py =  104.9, gain = -0.55, lag = 0.56 },
        },
    },
    [20115] = {
        slug = "20115_sasuke_uchiha_the_last", w = 391, h = 553,
        bands = {
            { name = "shin",   px =  195.5, py =  564.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  195.5, py =  406.5, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  195.5, py =  301.4, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  195.5, py =  240.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  195.5, py =  179.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  195.5, py =  105.1, gain = -0.55, lag = 0.56 },
        },
    },
    [20116] = {
        slug = "20116_sasuke_uchiha_valentine", w = 160, h = 558,
        bands = {
            { name = "shin",   px =   80.0, py =  569.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   80.0, py =  410.1, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   80.0, py =  304.1, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   80.0, py =  242.7, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   80.0, py =  181.3, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   80.0, py =  106.0, gain = -0.55, lag = 0.56 },
        },
    },
    [20117] = {
        slug = "20117_ryomen_sukuna_original", w = 180, h = 554,
        bands = {
            { name = "shin",   px =   90.0, py =  565.1, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   90.0, py =  407.2, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   90.0, py =  301.9, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   90.0, py =  241.0, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   90.0, py =  180.1, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   90.0, py =  105.3, gain = -0.55, lag = 0.56 },
        },
    },
    [20124] = {
        slug = "20124_roronoa_zoro_ano_novo", w = 255, h = 559,
        bands = {
            { name = "shin",   px =  127.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  127.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  127.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  127.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  127.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  127.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20125] = {
        slug = "20125_roronoa_zoro_carnaval", w = 215, h = 559,
        bands = {
            { name = "shin",   px =  107.5, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  107.5, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  107.5, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  107.5, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  107.5, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  107.5, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20126] = {
        slug = "20126_roronoa_zoro_cavaleiro_sombrio", w = 174, h = 559,
        bands = {
            { name = "shin",   px =   87.0, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   87.0, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   87.0, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   87.0, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   87.0, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   87.0, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20130] = {
        slug = "20130_barba_branca_guardiao", w = 323, h = 560,
        bands = {
            { name = "shin",   px =  161.5, py =  571.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  161.5, py =  411.6, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  161.5, py =  305.2, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  161.5, py =  243.6, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  161.5, py =  182.0, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  161.5, py =  106.4, gain = -0.55, lag = 0.56 },
        },
    },
    [20131] = {
        slug = "20131_satoru_gojo_batalha", w = 174, h = 559,
        bands = {
            { name = "shin",   px =   87.0, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =   87.0, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =   87.0, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =   87.0, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =   87.0, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =   87.0, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
    [20136] = {
        slug = "20136_roronoa_zoro_ronin_negro", w = 270, h = 559,
        bands = {
            { name = "shin",   px =  135.0, py =  570.2, gain =  0.00, lag = 0.00 },
            { name = "thigh",  px =  135.0, py =  410.9, gain =  0.25, lag = 0.10 },
            { name = "hip",    px =  135.0, py =  304.7, gain =  0.45, lag = 0.20 },
            { name = "waist",  px =  135.0, py =  243.2, gain =  0.70, lag = 0.32 },
            { name = "chest",  px =  135.0, py =  181.7, gain =  0.90, lag = 0.44 },
            { name = "head",   px =  135.0, py =  106.2, gain = -0.55, lag = 0.56 },
        },
    },
}
