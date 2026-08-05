# Familias de mecanica

Gerado por `tools/catalogar_mecanicas.py`. **96 kits**, **189 mecanicas distintas**.

## Mecanicas que o motor NAO le

Existem no kit e nunca acontecem em combate. Verificar uma a uma: algumas sao falso positivo (a flag e lida por outro caminho).

| mecanica | usada por | personagens |
|---|---|---|
| `cleanse` | 1 | Nami (Hora Do Cha) |

## Familias compartilhadas

Mecanicas usadas por tres ou mais kits, da familia mais fraca para a mais forte. Familia inteira na metade de baixo pode receber poder sem estourar o topo.

| mecanica | kits | forca media | personagens |
|---|---|---|---|
| `allAtkBuff` | 3 | 37.7% | Donquixote Doflamingo (Cantor), Roronoa Zoro (Natal), Monkey D. Luffy (Carnaval) |
| `allCrit` | 3 | 41.1% | Donquixote Doflamingo (Cantor), Gohan (Escolar), Roronoa Zoro (Natal) |
| `weaken` | 5 | 41.2% | Ino Yamanaka (Pascoa), Naruto Uzumaki (Natal), Gohan (Escolar), Nami, Monkey D. Luffy (Jiu Jitsu) |
| `bounce` | 3 | 44.5% | Borsalino Kizaru (Ace), Monkey D. Luffy (Volei), Sasuke Uchiha (The Last) |
| `healDamage` | 4 | 44.6% | Monkey D. Luffy (Box), Naruto Uzumaki (Doceria), Trafalgar Law (Dracula), Monkey D. Luffy (Miau) |
| `healCap` | 4 | 44.6% | Monkey D. Luffy (Box), Naruto Uzumaki (Doceria), Trafalgar Law (Dracula), Monkey D. Luffy (Miau) |
| `ignoreDef` | 20 | 48.0% | Monkey D. Luffy (Muay Thaii), Ryomen Sukuna (Original), Borsalino Kizaru (Ace), Satoru Gojo (Batalha), Naruto Uzumaki (Seis Caminhos), Roronoa Zoro (Ronin Negro) |
| `spLowest` | 4 | 48.0% | Nami (Praia), Monkey D. Luffy (Ano Novo Chines), Monkey D. Luffy (Praia), Nami (Cantora) |
| `bypassShield` | 7 | 48.2% | Satoru Gojo (Batalha), Naruto Uzumaki (Seis Caminhos), Dracule Mihawk (Cavaleiro), Sasuke Uchiha (Muay Thai), Monkey D. Luffy (Volei), Brook (Sans) |
| `spCost` | 10 | 49.8% | Monkey D. Luffy (Muay Thaii), Roronoa Zoro (Ano Novo), Roronoa Zoro (Gutts), Nami (Halloween), Sabo (Realeza), Nami (Devil) |
| `allEnemies` | 15 | 51.3% | Nami (Verao), Satoru Gojo (Onsen), Roronoa Zoro (Carnaval), Donquixote Doflamingo (Mafia), Monkey D. Luffy (Oriental), Boa Hancock (Maga Batalha) |
| `selfHealOnce` | 4 | 53.4% | Vegeta (SSJ Blue), Franky (Natal), Monkey D. Luffy (Molhado), Monkey D. Luffy (Monge) |
| `drainSp` | 3 | 55.8% | Hinata Hyuga ( Patins Gelo), Brook (Cavaleiro), Monkey D. Luffy (Astronauta) |
| `selfShield` | 4 | 56.9% | Vegeta (SSJ Blue), Charlotte Katakuri (Doce), Roronoa Zoro (Gutts), Crocodile (Mafioso 2) |
| `allShield` | 3 | 65.4% | Sakura Haruno (Praia), Monkey D. Luffy (Angelical), Monkey D. Luffy (Ano Novo Chines) |

## Kits com acao de ratio 0

25 kits tem pelo menos uma acao que nao causa dano nenhum -- ela vale so pelo efeito. Se o efeito for uma mecanica morta, a acao e um passe de turno.

| personagem | classe | forca | acoes sem dano | ratios |
|---|---|---|---|---|
| Roronoa Zoro (Ano Novo) | atk | 69.18% | 2 | 100/0/0 |
| Sakura Haruno (Praia) | suporte | 84.0% | 2 | 95/0/0 |
| Tony Tony Chopper (Natal) | suporte | 70.13% | 2 | 60/0/0 |
| Franky (Natal) | suporte | 52.37% | 2 | 80/0/0 |
| Nami (Hora Do Cha) | suporte | 30.17% | 2 | 100/0/0 |
| Barba Branca (Guardiao) | tank | 76.77% | 2 | 75/0/0 |
| Monkey D. Luffy (Box) | atk | 53.02% | 1 | 55/0/400 |
| Ryomen Sukuna (Original) | skill | 65.29% | 1 | 110/95/0 |
| Nami (Halloween) | skill | 54.05% | 1 | 90/150/0 |
| Ino Yamanaka (Pascoa) | skill | 51.54% | 1 | 90/150/0 |
| Goku (Kamehamehaha) | skill | 47.21% | 1 | 55/0/300 |
| Orochimaru (Magico) | skill | 46.63% | 1 | 35/175/0 |
| Nami (Devil) | skill | 44.4% | 1 | 95/140/0 |
| Trafalgar Law (Dracula) | skill | 40.57% | 1 | 100/170/0 |
| Monkey D. Luffy (Astronauta) | skill | 37.99% | 1 | 90/145/0 |
| Nami (Alice) | skill | 37.3% | 1 | 90/145/0 |
| Nami (Bruxa) | skill | 25.68% | 1 | 90/140/0 |
| Nami (Praia) | suporte | 68.04% | 1 | 85/0/170 |
| Donquixote Doflamingo (Cantor) | suporte | 45.31% | 1 | 85/0/190 |
| Nami (Cantora) | suporte | 38.52% | 1 | 110/130/0 |
| Vegeta (SSJ Blue) | tank | 70.82% | 1 | 95/165/0 |
| Kaido (Armadura Camadas) | tank | 60.5% | 1 | 90/160/0 |
| Roronoa Zoro (Gutts) | tank | 54.45% | 1 | 70/0/200 |
| Monkey D. Luffy (Monge) | tank | 44.93% | 1 | 100/0/300 |
| Crocodile (Mafioso 2) | tank | 36.43% | 1 | 85/150/0 |
