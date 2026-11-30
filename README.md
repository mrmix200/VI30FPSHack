# Mandy Smooth-Lite

An installer that makes GTA VI (the Xbox Series package running on PC through [Mandy](https://github.com/ProjectLeonida/mandy)) feel **much smoother** on mid-range PCs, using only options Mandy already has.

![Installer window](imagens/installer-window.png)

> Your real frame rate does not go up. What changes is the feel: the world moves at the right speed, frames arrive at an even pace and the screen shows about 4x as many frames. Controls still respond at your real frame rate.

## How it works

The game was made for 30 FPS on Xbox. On PC, through Mandy, it runs well below that, and three things make it feel heavy:

1. **Slow motion.** The game moves its world forward at most 1/15 s per frame. Below 15 FPS, everything runs slower than real time.
2. **Uneven pacing.** Frames arrive at uneven intervals, which feels worse than a low frame rate.
3. **Video memory at its limit.** On 8 GB cards Mandy has to wait for the card to free memory, which shows up as small stutters.

Smooth-Lite turns on four Mandy options:

| Option | What it does |
|---|---|
| `LEONIDA_SIM_MAX_STEP_MS` | Lets the world move 100–250 ms per frame: no more slow motion. |
| `LEONIDA_FG_LIMIT_FPS` | Reflex releases frames at a fixed limit, always at the same pace. |
| `LEONIDA_FRAME_GEN` | NVIDIA frame generation: 4x on RTX 50, 2x on RTX 40. |
| `LEONIDA_TITLE_GRAPHICS=performance` | Lighter game graphics: more free video memory. |

**The Reflex limit depends on your real frame rate**: `LIMIT = real FPS × multiplier`. Setting it too high is what causes pacing stutters. That is why the installer measures your frame rate from Mandy's logs and works everything out for you.

Tested on a Ryzen 7 5700X + RTX 5060 8 GB + 24 GB RAM, Series S profile: ~11 real FPS, ~44 on screen.

## What you need

- **Your own copy** of the game: the Xbox Series package, **version 1.0.2.1** (the folder that holds `game_scarlett_master.exe`).
- **Windows 11** and an **NVIDIA RTX 40 or 50** card (on other cards the installer still works, without frame generation).
- Git, Rust and Visual Studio 2022 Build Tools with C++. If any is missing, the installer offers to install it with `winget`.
- Recommended: **Resizable BAR** enabled in the BIOS. Mandy uses it to copy less memory.

## How to use

1. Download **`Mandy-Smooth-Lite.zip`** from [Releases](../../releases) (or **Code > Download ZIP**) and extract it.
2. Double-click **`Install-Mandy-Smooth-Lite.cmd`**. A window opens and shows what it found: your card, the programs, the game folder and your frame rate. It speaks **English or Portuguese** (it follows your Windows language; switch it in the top-right corner).
3. Check the folders and click **Install**. It:
   - downloads Mandy from the **official** repository and the DLSS files from NVIDIA's GitHub (through Mandy's own script);
   - builds Mandy on your PC;
   - creates the **`Play-Mandy-Smooth-Lite.cmd`** shortcut in the game folder.
4. Start the game with that shortcut. The first start takes a while: Mandy builds its shaders and the screen may stay black at first. Judge it from the second session on.
5. **After playing 5–10 minutes**, open the installer again and click **Recalibrate the shortcut only**. It measures your real frame rate and fixes the numbers.

Terminal use: `Install-Mandy-Smooth-Lite.cmd -Terminal` (asks questions) or `-Calibrate`. Options: `-Lang <en|pt>`, `-MandyDir`, `-GameDir`, `-Fps <n>`, `-Gen <0|2|3|4>`, `-NoLightGraphics`, `-Update`, `-NoUpdate`, `-NoBuild`, `-NoPrompt`.

## What the installer does NOT do

- It never downloads a prebuilt `.exe`: Mandy is built on your PC from the official repository.
- It never changes game files. Mandy's changes happen in memory, at load time.
- It never touches the Windows registry.
- It only installs programs with `winget` after you confirm.

The installer is plain text (`installer.ps1` and `installer-window.ps1`): you can read all of it before running it.

## Common problems

- **The game closes after the intro:** in the F1 menu, set the upscaler to "default (game)". On the Series S profile the game only accepts 1280x720; Ultra Performance (640x360) makes it close.
- **Pacing stutters:** do not change frame generation in the F1 menu while playing. The limit is worked out for one multiplier.
- **Small stutters now and then:** almost always full video memory, not shaders. Close your browser and Discord before playing.
- **Controls feel delayed:** that is frame generation itself, which holds one real frame to create the ones in between.

## Manual setup

To write the shortcut by hand, use the table and template below (images in Portuguese; `LIMITE` = LIMIT, `TEMPO` = TIME STEP, `GEN` = frame generation).

![Tuning table](imagens/4-tabela.png)
![Shortcut](imagens/3-atalho.png)

## Credits

All the emulation work belongs to [Mandy (ProjectLeonida)](https://github.com/ProjectLeonida/mandy) and the projects it comes from. This repository only combines and works out options Mandy already offers. No game files are included or linked here.

## License

The installer, this README and the images are under the [MIT](LICENSE) license. Mandy, which the installer downloads and builds, has its own license (GPL-3.0).

---

### Português

![Janela do instalador](imagens/installer-window-pt.png)

Instalador que deixa o GTA VI no Mandy muito mais fluido: geração de quadros, Reflex com ritmo uniforme, fim da câmera lenta e gráficos mais leves. O FPS real não aumenta; a sensação de fluidez, sim.

1. Baixe o zip em [Releases](../../releases) e extraia.
2. Dê dois cliques em `Install-Mandy-Smooth-Lite.cmd`. A janela abre em português num Windows em português (dá para trocar o idioma no canto de cima).
3. Confira as pastas e clique em **Instalar**. Ele baixa o Mandy oficial, compila no seu PC e cria o atalho `Play-Mandy-Smooth-Lite.cmd` na pasta do jogo.
4. Abra o jogo pelo atalho. A primeira vez demora (o Mandy monta os shaders).
5. Depois de jogar 5–10 minutos, abra o instalador de novo e clique em **Só recalibrar o atalho**.

Requisitos: a sua cópia do jogo (Xbox Series, versão 1.0.2.1), Windows 11 e placa NVIDIA RTX 40 ou 50. Não troque a geração de quadros no F1 durante o jogo.
