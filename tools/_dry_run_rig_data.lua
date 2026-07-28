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

    [99999] = {
        slug = "teste", w = 1, h = 1,
        bands = {
            { name = "x", px = 1.0, py = 1.0, gain = 0.00, lag = 0.00 },
        },
    },
}
