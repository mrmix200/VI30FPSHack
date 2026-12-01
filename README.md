<div align="center">

# Mandy Smooth-Lite

**Make GTA VI on [Mandy](https://github.com/ProjectLeonida/mandy) feel much smoother on mid-range PCs.**
Frame generation · even Reflex pacing · no more slow motion · lighter graphics

[**⬇ Download the installer**](../../releases/latest) · [Manual shortcut](#manual-shortcut) · [Português](#português)

![Mandy Smooth-Lite](imagens/banner.png)

</div>

> **Your real frame rate does not go up.** What changes is the feel: the world moves at the right speed, frames arrive at an even pace and the screen shows about 4x as many frames. Controls still respond at your real frame rate.

## Two ways to use it

| | [Installer](#installer-recommended) (recommended) | [Manual shortcut](#manual-shortcut) |
|---|---|---|
| For | Anyone, even without Mandy installed | People who already run Mandy |
| What you do | Double-click, check two folders, click **Install** | Copy one `.cmd`, edit four lines |
| Tuning | Measures your real FPS from Mandy's logs and works out the numbers | You pick the numbers from a table |
| Downloads Mandy | Yes, from the official repository, and builds it on your PC | No |

## What it does

| Mandy option | Effect |
|---|---|
| `LEONIDA_SIM_MAX_STEP_MS` | The game moves its world at most 1/15 s per frame, so below 15 FPS everything runs in slow motion. This lets it move 100–200 ms per frame: right speed again. |
| `LEONIDA_FG_LIMIT_FPS` | Reflex releases frames at a fixed limit, always at the same pace. |
| `LEONIDA_FRAME_GEN` | NVIDIA frame generation: 4x on RTX 50, 2x on RTX 40. |
| `LEONIDA_TITLE_GRAPHICS=performance` | Lighter game graphics (shorter detail distance, less grass, no ray-traced shadows): more free video memory, fewer small stutters on 8 GB cards. |
| `LEONIDA_PIPELINE_WAIT_MS=0` | Never freezes waiting for a shader that is not compiled yet: the object shows up a moment later instead. |

Tested on a Ryzen 7 5700X + RTX 5060 8 GB + 24 GB RAM, Series S profile: ~11 real FPS, ~44 on screen.

> [!WARNING]
> **Side effect: physics glitches.** The real-time speed fix lets the world move 100–200 ms in one frame instead of the 33 ms the game was made for. Big steps confuse the physics: **boats can fly into the air**, vehicles can bounce or clip through things, and objects can jump. It is the price of no slow motion.
> To reduce it, use a smaller step (`STEP=100` is the lowest). To remove it, set `STEP=0` (the slow motion comes back). With the installer: edit the `LEONIDA_SIM_MAX_STEP_MS` value in `Play-Mandy-Smooth-Lite.cmd`.

## Requirements

- **Your own copy** of the game: the Xbox Series package, **version 1.0.2.1** (the folder with `game_scarlett_master.exe`).
- **Windows 11** and an **NVIDIA RTX 40 or 50** card (other cards work without frame generation).
- Recommended: **Resizable BAR** enabled in the BIOS (Mandy copies less memory with it).

## Installer (recommended)

![Installer window](imagens/installer-window.png)

1. Download **`Mandy-Smooth-Lite-vX.Y.zip`** from [Releases](../../releases/latest) and extract it.
2. Double-click **`Install-Mandy-Smooth-Lite.cmd`**. A window shows what it found: your card, Git / Rust / Visual Studio, the game folder and your real FPS. It speaks English or Portuguese (top-right corner).
3. Check the folders and click **Install**. It downloads the **official** Mandy and NVIDIA's DLSS files, builds Mandy on your PC and creates **`Play-Mandy-Smooth-Lite.cmd`** in the game folder. Missing programs are installed with `winget` only after you confirm.
4. Play with that shortcut. The first start translates shaders (a few minutes); judge it from the second session on.
5. After 5–10 minutes of play, open the installer again and click **Recalibrate the shortcut only**.

Terminal: `Install-Mandy-Smooth-Lite.cmd -Terminal` or `-Calibrate`; options `-Lang <en|pt>`, `-MandyDir`, `-GameDir`, `-Fps`, `-Gen`, `-NoLightGraphics`, `-Update`, `-NoBuild`.

## Manual shortcut

For people who already run Mandy (including `d3d12\Get-NVIDIA-DLSS.cmd` for frame generation):

1. Put **[`Play-Mandy-Smooth-Lite.cmd`](Play-Mandy-Smooth-Lite.cmd)** in the **game folder**, next to `game_scarlett_master.exe`.
2. Open it in Notepad and edit the four `set` lines: `MANDY` (Mandy's folder), `GEN` (`4` on RTX 50, `2` on RTX 40), `LIMIT` and `STEP` from the table below.
3. Double-click it to play.

**LIMIT = real FPS × GEN** (real FPS = the F3 number without frame generation). When unsure, round your FPS **down**: a LIMIT that is too high causes pacing stutters.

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

## Common problems

- **The game closes after the intro:** in the F1 menu, set the upscaler to "default (game)". On the Series S profile the game only accepts 1280x720; Ultra Performance (640x360) makes it close.
- **Pacing stutters:** do not change frame generation in the F1 menu while playing, and check that LIMIT is not above your real FPS × GEN.
- **Small stutters now and then:** almost always full video memory. Close your browser and Discord before playing.
- **Controls feel delayed:** that is frame generation itself, which holds one real frame to create the ones in between.
- **First sessions stutter:** shaders are still being compiled; it gets smooth after 1–2 sessions.
- **Boats flying, vehicles bouncing, physics glitches:** side effect of the real-time speed fix (see the warning above). Lower `STEP` to 100, or set it to `0` to turn the fix off.

## Is it safe?

- No prebuilt `.exe` anywhere: the installer is plain text ([`installer.ps1`](installer.ps1), [`installer-window.ps1`](installer-window.ps1)), and Mandy is built on your PC from its official repository.
- The files in the release zip are the same as the files in this repository.
  SHA-256 of `Mandy-Smooth-Lite-v1.3.zip`: `85089B0BFF71702D7D90772859D4F9385DCE4EE552DE8D2B4263068B39459DAE`
- It never changes game files or the Windows registry.

## Credits and license

All the emulation work belongs to [Mandy (ProjectLeonida)](https://github.com/ProjectLeonida/mandy) and the projects it comes from; this only combines options Mandy already offers. No game files are included or linked here. This repository is under the [MIT](LICENSE) license; Mandy has its own (GPL-3.0).

---

## Português

![Janela do instalador](imagens/installer-window-pt.png)

Deixa o GTA VI no Mandy **muito mais fluido** em PCs medianos: geração de quadros, Reflex com ritmo uniforme, fim da câmera lenta e gráficos mais leves. O FPS real não sobe; a sensação de fluidez, sim.

**Instalador (recomendado):**
1. Baixe o **`Mandy-Smooth-Lite-vX.Y.zip`** em [Releases](../../releases/latest) e extraia.
2. Dê dois cliques em **`Install-Mandy-Smooth-Lite.cmd`**. A janela abre em português num Windows em português.
3. Confira as pastas e clique em **Instalar**. Ele baixa o Mandy oficial, compila no seu PC e cria o atalho `Play-Mandy-Smooth-Lite.cmd` na pasta do jogo.
4. Jogue pelo atalho. A primeira vez demora (o Mandy monta os shaders).
5. Depois de jogar 5–10 minutos, abra o instalador de novo e clique em **Só recalibrar o atalho**.

**Atalho manual (para quem já tem o Mandy):** coloque o [`Play-Mandy-Smooth-Lite.cmd`](Play-Mandy-Smooth-Lite.cmd) na pasta do jogo, abra no Bloco de Notas e ajuste `MANDY`, `GEN`, `LIMIT` e `STEP` pela tabela acima (**LIMIT = FPS real × GEN**; na dúvida, arredonde o FPS para baixo).

Requisitos: a sua cópia do jogo (Xbox Series, v1.0.2.1), Windows 11 e placa NVIDIA RTX 40 ou 50. Não troque a geração de quadros no F1 durante o jogo. Se o jogo fechar depois da intro, deixe o upscale do F1 em "padrão (game)".

> [!WARNING]
> **Efeito colateral: bugs na física.** A correção da câmera lenta deixa o mundo avançar 100–200 ms num quadro só, em vez dos 33 ms para que o jogo foi feito. Saltos grandes confundem a física: **barcos podem sair voando**, carros podem quicar ou atravessar coisas e objetos podem dar pulos. É o preço de não ter câmera lenta.
> Para diminuir, use um `STEP` menor (100 é o mínimo). Para tirar, coloque `STEP=0` (a câmera lenta volta). No atalho do instalador, mude o valor de `LEONIDA_SIM_MAX_STEP_MS` no `Play-Mandy-Smooth-Lite.cmd`.
