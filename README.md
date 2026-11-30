# Mandy Fluido-Leve

Instalador que deixa o GTA VI (pacote de Xbox Series rodando no PC pelo [Mandy](https://github.com/ProjectLeonida/mandy)) **muito mais fluido** em PCs medianos, só com opções que já existem no próprio Mandy.

![Modo Fluido-Leve](imagens/1-capa.png)

> O FPS real não aumenta. O que muda é a sensação: o mundo anda na velocidade certa, os quadros chegam num ritmo uniforme e a tela mostra ~4x mais quadros. O controle continua respondendo pelo FPS real.

## Como funciona

O jogo foi feito para 30 FPS no Xbox. No PC, pelo Mandy, ele roda bem abaixo disso, e aí aparecem três problemas:

1. **Câmera lenta.** O jogo avança o mundo no máximo 1/15 s por quadro. Abaixo de 15 FPS, tudo anda mais devagar que o relógio real.
2. **Ritmo irregular.** Os quadros chegam em intervalos diferentes, e isso incomoda mais que o FPS baixo.
3. **Memória de vídeo no limite.** Em placas de 8 GB, o Mandy precisa esperar a placa liberar memória, e isso vira travadinha.

O modo Fluido-Leve liga quatro opções do Mandy:

| Opção | O que faz |
|---|---|
| `LEONIDA_SIM_MAX_STEP_MS` | Deixa o mundo avançar até 100–250 ms por quadro: fim da câmera lenta. |
| `LEONIDA_FG_LIMIT_FPS` | O Reflex solta os quadros num limite fixo, sempre no mesmo ritmo. |
| `LEONIDA_FRAME_GEN` | Geração de quadros da NVIDIA: 4x nas RTX 50, 2x nas RTX 40. |
| `LEONIDA_TITLE_GRAPHICS=performance` | Gráficos do jogo mais leves: sobra memória de vídeo. |

O **limite do Reflex depende do seu FPS real**: `LIMITE = FPS real × multiplicador`. Errar esse número para cima é o que causa travadinhas de ritmo. Por isso o instalador mede o seu FPS pelos logs do Mandy e calcula tudo sozinho.

Testado num Ryzen 7 5700X + RTX 5060 8 GB + 24 GB de RAM, perfil Series S: ~11 FPS reais, ~44 na tela.

## O que você precisa

- A **sua própria cópia** do jogo: pacote de Xbox Series, **versão 1.0.2.1** (a pasta que tem o `game_scarlett_master.exe`).
- **Windows 11** e uma placa **NVIDIA RTX 40 ou 50** (em outras placas o instalador funciona, mas sem geração de quadros).
- Git, Rust e Visual Studio 2022 Build Tools com C++. Se faltar algum, o instalador oferece instalar pelo `winget`.
- Recomendado: **Resizable BAR** ligado na BIOS. O Mandy usa para copiar menos memória.

## Como usar

1. Baixe este repositório (botão **Code > Download ZIP**) e extraia.
2. Dê dois cliques em **`Instalar-Mandy-Fluido-Leve.cmd`** e responda as perguntas. Ele:
   - detecta a placa e escolhe a geração de quadros;
   - confere os programas necessários;
   - baixa o Mandy do repositório **oficial** e os arquivos do DLSS do GitHub da NVIDIA (pelo script do próprio Mandy);
   - compila o Mandy no seu PC;
   - acha a pasta do jogo;
   - calcula o limite e o tempo pelo seu FPS real;
   - cria o atalho **`Jogar-Mandy-Fluido-Leve.cmd`** na pasta do jogo.
3. Abra o jogo pelo atalho. Na primeira vez demora: o Mandy monta os shaders e pode ficar com tela preta no começo. Julgue a partir da segunda sessão.
4. **Depois de jogar uns 5–10 minutos**, rode de novo para ajustar ao seu FPS de verdade:

   ```
   Instalar-Mandy-Fluido-Leve.cmd -Calibrar
   ```

Opções para quem prefere a linha de comando: `-MandyDir`, `-GameDir`, `-Fps <n>`, `-Gen <0|2|3|4>`, `-SemGraficosLeves`, `-NaoAtualizar`, `-NaoCompilar`, `-SemPerguntas`.

## O que o instalador NÃO faz

- Não baixa nenhum `.exe` pronto: o Mandy é compilado no seu PC a partir do repositório oficial.
- Não altera arquivos do jogo. As mudanças do Mandy são feitas na memória, ao carregar.
- Não mexe no registro do Windows.
- Só instala programas pelo `winget` se você responder **s**.

O instalador é texto puro (`instalador.ps1`): dá para ler tudo antes de rodar.

## Problemas comuns

![Problemas comuns](imagens/5-problemas.png)

- **Fecha depois da intro:** no F1, deixe o upscale em "padrão (game)". No perfil Series S o jogo só aceita 1280x720; o Ultra Performance (640x360) faz ele fechar.
- **Ritmo travando:** não troque a geração de quadros no F1 durante o jogo. O limite foi calculado para um multiplicador só.
- **Travadinhas de vez em quando:** quase sempre é memória de vídeo cheia, não shader. Feche navegador e Discord antes de jogar.
- **Controle atrasado:** é da geração de quadros, que segura um quadro real para criar os do meio.

## Ajuste manual

Se preferir montar o atalho na mão, use a tabela e o modelo abaixo.

![Tabela de ajuste](imagens/4-tabela.png)
![Atalho](imagens/3-atalho.png)

## Créditos

Todo o trabalho de emulação é do [Mandy (ProjectLeonida)](https://github.com/ProjectLeonida/mandy) e dos projetos de onde ele vem. Este repositório só junta e calcula opções que o Mandy já oferece. Nenhum arquivo do jogo é incluído ou indicado aqui.

## Licença

O instalador, o README e as imagens deste repositório estão sob a licença [MIT](LICENSE). O Mandy, que o instalador baixa e compila, tem a licença dele (GPL-3.0).
