# Mandy Smooth-Lite

A one-file mod that makes GTA VI (the Xbox Series package running on PC through [Mandy](https://github.com/ProjectLeonida/mandy)) feel **much smoother** on mid-range PCs. It is a shortcut that starts Mandy with the right options: nothing to install, nothing changed in the game files.

![Smooth-Lite](imagens/1-capa.png)

> Your real frame rate does not go up. What changes is the feel: the world moves at the right speed, frames arrive at an even pace and the screen shows about 4x as many frames. Controls still respond at your real frame rate.

## What it does

| Option | What it does |
|---|---|
| `LEONIDA_SIM_MAX_STEP_MS` | The game moves its world at most 1/15 s per frame, so below 15 FPS everything runs in slow motion. This lets it move 100–200 ms per frame: right speed again. |
| `LEONIDA_FG_LIMIT_FPS` | Reflex releases frames at a fixed limit, always at the same pace. |
| `LEONIDA_FRAME_GEN` | NVIDIA frame generation: 4x on RTX 50, 2x on RTX 40. |
| `LEONIDA_TITLE_GRAPHICS=performance` | Lighter game graphics (shorter detail distance, less grass, no ray-traced shadows): more free video memory, fewer small stutters on 8 GB cards. |
| `LEONIDA_PIPELINE_WAIT_MS=0` | Never freezes waiting for a shader that is not compiled yet: the object shows up a moment later instead. |

## How to use

You need Mandy working first (see [Mandy's README](https://github.com/ProjectLeonida/mandy), including `d3d12\Get-NVIDIA-DLSS.cmd` for frame generation), your own copy of the game (Xbox Series, **v1.0.2.1**), Windows 11 and an NVIDIA RTX 40 or 50.

1. Download **[`Play-Mandy-Smooth-Lite.cmd`](Play-Mandy-Smooth-Lite.cmd)** (or **Code > Download ZIP**) and put it in the **game folder**, next to `game_scarlett_master.exe`.
2. Open it in Notepad and edit the four `set` lines at the top:
   - `MANDY`: the folder where Mandy is (the one with `scripts\play-d3d12.ps1`);
   - `GEN`: `4` on RTX 50, `2` on RTX 40;
   - `LIMIT` and `STEP`: from the table below, by your **real** FPS (the number in the F3 panel without frame generation).
3. Double-click it to play. Do **not** change frame generation in the F1 menu while playing.

### Tuning table

**LIMIT = real FPS × GEN.** When unsure, round your FPS **down**: a LIMIT that is too high is what causes pacing stutters.

| Real FPS | LIMIT (GEN=4) | LIMIT (GEN=2) | STEP |
|---|---|---|---|
| 7 | 28 | 14 | 200 |
| 8 | 32 | 16 | 200 |
| 9 | 36 | 18 | 125 |
| 10 | 40 | 20 | 125 |
| **11** | **44** | **22** | **100** |
| 12 | 48 | 24 | 100 |
| 13 | 52 | 26 | 100 |
| 14 | 56 | 28 | 100 |
| 15+ | FPS × 4 | FPS × 2 | 100 |

Tested on a Ryzen 7 5700X + RTX 5060 8 GB + 24 GB RAM, Series S profile: ~11 real FPS (LIMIT 44, STEP 100), ~44 on screen.

## Common problems

- **The game closes after the intro:** in the F1 menu, set the upscaler to "default (game)". On the Series S profile the game only accepts 1280x720; Ultra Performance (640x360) makes it close.
- **Pacing stutters:** your LIMIT is too high for your real FPS (use a lower row), or frame generation was changed in F1.
- **Small stutters now and then:** almost always full video memory. Close your browser and Discord before playing.
- **Controls feel delayed:** that is frame generation itself, which holds one real frame to create the ones in between.
- **First sessions stutter:** Mandy and the driver are still compiling shaders. It gets smooth after 1–2 sessions.

## Credits and license

All the emulation work belongs to [Mandy (ProjectLeonida)](https://github.com/ProjectLeonida/mandy) and the projects it comes from; this only combines options Mandy already offers. No game files are included or linked here. This shortcut and README are under the [MIT](LICENSE) license; Mandy has its own (GPL-3.0).

---

## Português

Um mod de um arquivo só que deixa o GTA VI no Mandy **muito mais fluido** em PCs medianos: é um atalho que abre o Mandy com as opções certas. Nada para instalar, nenhum arquivo do jogo alterado. O FPS real não sobe; a sensação de fluidez, sim.

Precisa do Mandy funcionando (veja o [README do Mandy](https://github.com/ProjectLeonida/mandy), incluindo o `d3d12\Get-NVIDIA-DLSS.cmd`), da sua cópia do jogo (Xbox Series, **v1.0.2.1**), Windows 11 e placa NVIDIA RTX 40 ou 50.

1. Baixe o **[`Play-Mandy-Smooth-Lite.cmd`](Play-Mandy-Smooth-Lite.cmd)** e coloque na **pasta do jogo**, ao lado do `game_scarlett_master.exe`.
2. Abra no Bloco de Notas e ajuste as quatro linhas `set` do começo:
   - `MANDY`: a pasta onde está o Mandy;
   - `GEN`: `4` na RTX 50, `2` na RTX 40;
   - `LIMIT` e `STEP`: pela tabela acima, a partir do seu FPS **real** (o número do F3 sem a geração de quadros). **LIMIT = FPS real × GEN**; na dúvida, arredonde o FPS para baixo.
3. Dê dois cliques para jogar. **Não** troque a geração de quadros no F1 durante o jogo.

Se o jogo fechar depois da intro, deixe o upscale do F1 em "padrão (game)". As primeiras 1–2 sessões ainda compilam shaders e podem travar um pouco.
