# Sway no Debian — simples, modular e portatil

Configuracao Gruvbox leve do **Sway + Waybar + Wofi**, pensada para desktops,
notebooks, maquinas antigas e computadores com diferentes monitores.
Os pacotes vem dos repositorios oficiais do Debian, exceto o **VS Code**
(repositorio da Microsoft) e o **Claude Code** (instalador oficial da Anthropic).
Nada e reiniciado automaticamente.

## Instalacao

**Debian 12 (Bookworm) ou 13 (Trixie)**, com aceleracao grafica/driver
compativel com Wayland e um usuario com acesso ao `sudo`:

```bash
git clone https://github.com/ArcoverdePedro/swaydebian.git
cd swaydebian
./install.sh        # instala tudo; a unica pergunta e o teclado, no inicio
# reinicie, entre na sessao e rode:
./post-install.sh   # Git e login no GitHub
```

A instalacao fornece compositor, terminal Foot, menu Wofi, Waybar, navegador
Firefox ESR, gerenciador PCManFM, PipeWire, applet de rede, bloqueio de tela,
notificacoes, capturas de tela, fontes comuns e a tela de login **greetd +
wlgreet**, habilitada para o proximo boot. Se ja houver outro gerenciador de
login (GDM, SDDM...), ele e mantido: escolha nele a sessao **Sway
(swaydebian)**. Em um TTY, execute `swaydebian-session`.
Detalhes em [Tela de login](#tela-de-login).

Programas para abrir arquivos pelo PCManFM: **Ristretto** (imagens), **Atril**
(PDF), **mpv** (video e audio) e **Xarchiver** (compactados). Para trocar o padrao
de um tipo, use "Abrir com" no PCManFM. Pendrives e lixeira funcionam nele.

O sistema fica sempre em ingles (`en_US.UTF-8`). Atualizacoes do Debian estavel,
inclusive de seguranca, sao instaladas sozinhas, sem reiniciar o computador.
Impressoras: `system-config-printer`. Bluetooth: icone na barra.

Para nao instalar a tela de login, use `./install.sh --no-login`. Para instalar
somente ela, use `./scripts/setup-login.sh`.

Se os pacotes ja estiverem instalados ou se quiser apenas atualizar os dotfiles:

```bash
./install.sh --config-only
```

O comando antigo `./debian_coisas.sh` continua funcionando e chama o novo
instalador. Cada instalacao salva os diretorios substituidos em
`~/.local/share/swaydebian/backups/`; o arquivo `sway/local.conf` existente
sempre e preservado. **Nunca execute os scripts com `sudo ./install.sh`.**

## Estrutura

```text
install.sh                     Instalacao completa e backup
post-install.sh                Git e login no GitHub (depois da instalacao)
debian_coisas.sh              Alias de compatibilidade
scripts/setup-system.sh       Idioma, atualizacoes, impressao e programas padrao
scripts/setup-login.sh        greetd, wlgreet e sessao Sway (chamado pelo install.sh)
scripts/setup-gpu.sh          Ajuste de NVIDIA antiga (chamado pelo install.sh)
scripts/diagnostico.sh        Pistas de travamentos nos logs (somente leitura)
session/                      Sessao Sway e ajustes do nouveau
session/greetd/
  config.toml                 greetd: abre o Sway da tela de login
  config-texto.toml           greetd com login em texto (Debian 12)
  sway-config                 Sway isolado, so para o wlgreet
  wlgreet.toml                Cores e sessao aberta pelo login
scripts/install-dev.sh        Ferramentas, VS Code e Claude Code (chamado pelo install.sh)
session/mimeapps.list         Programas padrao por tipo de arquivo
sway/config                   Configuracao principal: inclui os modulos
sway/config.d/
  10-aparencia.conf           Tema, bordas, gaps e wallpaper
  20-entrada.conf             Touchpad, sem ID de dispositivo fixo
  30-atalhos.conf             Atalhos, volume, brilho e screenshots
  40-sessao.conf              Waybar, rede, polkit, notificacoes e bloqueio
sway/local.conf.example       Exemplo de ajustes especificos da maquina
swaylock/                     Aparencia da tela de bloqueio (cores e imagem)
waybar/                       Barra de status
wofi/                         Menu de aplicativos
gtk-3.0/                      Tema GTK
wallpaper/wallpaper.png       Fundo de tela
User/                         Modelos opcionais para o VS Code
fastfetch/                    Modelo opcional do Fastfetch
```

## Configuracao por computador

A deteccao de monitores e resolucao fica com o Sway; o teclado e perguntado na
instalacao e gravado no `local.conf`.
Para alterar preferencia de teclado, escala ou posicao dos monitores, **edite
apenas** `~/.config/sway/local.conf`, carregado apos os modulos:

```sway
# Teclado brasileiro ABNT2
input type:keyboard {
    xkb_layout br
    xkb_variant abnt2
}

# Exemplo de notebook HiDPI (habilite somente se tiver eDP-1)
# output eDP-1 scale 1.25
```

Descubra monitores com `swaymsg -t get_outputs` e entradas com
`swaymsg -t get_inputs`. Evite colocar identificadores de GPU, EDID ou
nome de monitor nos modulos compartilhados. Para escolher outra fonte,
terminal, layout de teclado ou mudar atalhos, edite os modulos ou personalize
o arquivo local.

## Atalhos basicos

| Atalho | Acao |
|---|---|
| Super+Enter | Terminal Foot |
| Super+D | Menu Wofi |
| Super+Shift+F | PCManFM |
| Super+Shift+Q | Fechar janela |
| Super+H/J/K/L | Mover foco |
| Super+Shift+H/J/K/L | Mover janela |
| Super+1…0 | Espacos 1…10 |
| Super+Shift+1…0 | Mover janela ao espaco |
| Super+F | Tela cheia |
| Super+R | Redimensionar |
| Super+Shift+C | Recarregar configuracao |
| Super+Shift+E | Sair da sessao |
| Ctrl+Alt+Del | Bloquear a tela |
| Print / Shift+Print | Capturar tela / area: salva em `Pictures/Screenshots` e copia |
| Teclas de volume e brilho | Ajustes quando o hardware oferece suporte |

O modulo de bateria so exibe informacoes quando a maquina possui bateria;
os atalhos de brilho sao inofensivos em equipamentos sem backlight.
O volume e limitado a 100% para evitar amplificacao excessiva.

## Ferramentas de desenvolvimento

O `install.sh` chama `scripts/install-dev.sh`, que instala ferramentas dos repositorios Debian, adiciona o repositorio oficial da
Microsoft e instala o VS Code (`code`) e o Claude Code (`claude`). Os modelos de
`User/` vao para `~/.config/Code/User` sem sobrescrever arquivos existentes.
Chrome, Docker e outras ferramentas pesadas ficam
por conta do usuario.

## Pos-instalacao: Git e GitHub

```bash
./post-install.sh
```

Rode quando tiver acesso ao GitHub. Pede nome/e-mail do Git (se ainda nao
configurados) e faz `gh auth login`: sem navegador na maquina, escolha colar
um token (crie em github.com/settings/tokens) ou o login por codigo, abrindo a
URL em outro aparelho.

As extensoes do VS Code vem da sua conta: no icone de conta, escolha
**Backup and Sync Settings** e entre com o GitHub.

## Travamentos com placas NVIDIA (nouveau)

O driver livre `nouveau` pode congelar o computador inteiro quando usa
aceleracao 3D, principalmente em placas antigas. O `install.sh` verifica a
placa e, se for uma NVIDIA **anterior a geracao Maxwell** (ate a maioria das
GeForce 600/700), que nao tem driver proprietario atual no Debian 12/13:

- desliga a aceleracao 3D do driver (`nouveau noaccel=1`);
- faz o Sway e os aplicativos desenharem pela CPU (`WLR_RENDERER=pixman` e
  `LIBGL_ALWAYS_SOFTWARE=1`), inclusive ao abrir o Sway por um TTY.

O custo e mais uso de CPU em videos e jogos. Outras placas, ou uma NVIDIA
antiga ja usando driver proprietario, nao recebem esse ajuste. Em uma NVIDIA
mais nova com `nouveau`, so a sessao `swaydebian` desenha pela CPU; para
reativar a aceleracao nela, use `export SWAYDEBIAN_ACCEL=1` em `~/.profile`.

- Ver a deteccao, sem alterar nada: `./scripts/setup-gpu.sh --check`.
- Instalar sem o ajuste: `./install.sh --no-gpu`.
- Desfazer em uma placa antiga: `./scripts/setup-gpu.sh --revert`.
- Se ainda travar: `./scripts/diagnostico.sh` logo depois de reiniciar.
- Voltar ao login por TTY: `sudo systemctl disable greetd`.

## Tela de login

```text
systemd
└── greetd (root; autentica pelo PAM)
    ├── antes do login, como usuario _greetd:
    │   └── swaydebian-session → Sway isolado → wlgreet
    └── depois do login, como o seu usuario:
        └── swaydebian-session → Sway com a sua configuracao
```

- O **greetd** abre a tela de login no TTY 7, confere a senha pelo PAM
  (`/etc/pam.d/greetd`, do pacote) e abre a sessao. Ao sair dela, o login volta.
- O **wlgreet** so desenha a tela e repassa usuario e senha ao greetd. Digite o
  usuario, Enter, a senha, Enter.
- O Sway do login usa `/etc/greetd/swaydebian/sway-config`: sem barra, menu,
  terminal, XWayland ou arquivos do usuario. Roda como `_greetd`, conta sem
  senha criada pelo pacote. O acesso a video e teclado vem do systemd-logind;
  nao e preciso por a conta em nenhum grupo.
- Dependencias: `greetd` e `wlgreet`, ambos do Debian.

| Tecla | Na tela de login |
|---|---|
| Ctrl+U | Recomecar pelo usuario |
| Esc | Reabrir o wlgreet (necessario ao voltar de um TTY) |
| Super+Shift+E | Desligar ou reiniciar (clique com o mouse) |
| Ctrl+Alt+F2 | Ir para um TTY. Ctrl+Alt+F7 volta: **tecle Esc** antes de digitar |

**Debian 12:** o pacote `wlgreet` so existe a partir do Debian 13. No 12, o
greetd pede usuario e senha em texto e abre a mesma sessao. Depois de atualizar
para o 13, rode `./scripts/setup-login.sh` de novo para ter a tela grafica.

**Quem usava o LightDM deste projeto:** no Debian 13, o instalador o desabilita e
ativa o greetd; no 12, ele e mantido. O pacote continua instalado, mas retido
(`apt-mark hold`), pois ao ser atualizado voltaria a ser o login padrao. O
`config.toml` anterior do greetd vai para `/var/backups/swaydebian/`.
Para voltar a ele:

```bash
sudo systemctl disable greetd
sudo apt-mark unhold lightdm
sudo systemctl enable lightdm   # vale no proximo boot
```

Com tudo funcionando, remova-o se quiser:
`sudo apt-mark unhold lightdm && sudo apt purge lightdm lightdm-gtk-greeter`.

### Cores e teclado

As cores sao as de `swaylock/config`. Edite `session/greetd/wlgreet.toml` (caixa e
textos) e a linha `output * bg` de `session/greetd/sway-config` (fundo), depois rode
`./scripts/setup-login.sh`. No `wlgreet.toml`, cada cor e o hexadecimal dividido por
255: `4a90d9` vira `0.29`, `0.565`, `0.851`.

| Secao | Uso |
|---|---|
| `[background]` / `[border]` | Interior e contorno da caixa |
| `[headline]` | A palavra "Login" |
| `[prompt]` / `[promptErr]` | Perguntas e texto digitado / avisos |

O teclado e copiado do seu `~/.config/sway/local.conf` (ou do Debian). Se muda-lo
depois, rode `./scripts/setup-login.sh` de novo.

O wlgreet nao permite trocar fonte, textos, tamanho da caixa (1024x128) nem
espessura da borda, e nao tem imagem de fundo, lista de usuarios, escolha de
sessao ou relogio. `scale = 2` aumenta a nitidez em telas HiDPI, mas reduz a caixa.

**Senha errada:** o wlgreet fecha sem mostrar mensagem e a tela volta a pedir o
usuario em alguns segundos.

**Senha comecada por `!`:** o wlgreet a trata como um comando e **mostra o texto na
tela**. Troque a senha com `passwd` ou entre por um TTY.

### Testar

```bash
sway -C -c /etc/greetd/swaydebian/sway-config  # sintaxe (Debian 13)
systemctl is-enabled greetd                    # deve responder "enabled"
systemctl status greetd                        # depois de reiniciar
journalctl -b -u greetd                        # autenticacao e servico
journalctl -b -t swaydebian-greeter            # Sway e wlgreet do login
```

### Se a tela de login falhar

1. Pressione **Ctrl+Alt+F2** e entre com usuario e senha no terminal.
2. Veja o motivo com os comandos `journalctl` acima.
3. Para trabalhar enquanto isso, abra o desktop dali mesmo: `swaydebian-session`.
   Se ele tambem falhar, o erro aparece no proprio terminal.
4. Depois de cinco falhas seguidas, o systemd para de tentar. Corrigido o
   problema: `sudo systemctl reset-failed greetd && sudo systemctl restart greetd`.
5. Para usar so o TTY a partir do proximo boot: `sudo systemctl disable greetd`.
   Para reativar: `sudo systemctl enable greetd`.

Se nem o TTY abrir, edite a entrada do Debian no menu do GRUB (tecla `e`),
acrescente `systemd.unit=multi-user.target` ao fim da linha `linux` e pressione F10.

## Verificacao e diagnostico

```bash
sway -C -c ~/.config/sway/config  # validar a sintaxe
swaymsg reload                    # recarregar sessao em execucao
swaymsg -t get_outputs            # listar monitores
journalctl --user -b -p warning   # diagnosticar servicos de usuario
```

**Compatibilidade:** funciona em varios tipos de PC, mas nenhum conjunto
de dotfiles garante Sway em *todo* hardware. Intel/AMD com drivers Mesa
normalmente sao o caminho mais simples; placas NVIDIA com driver proprietario
podem exigir configuracao especifica ou apresentar incompatibilidade com
wlroots/Sway; com esse driver em uso, a tela de login nao e trocada. A instalacao inclui firmware comum de Wi-Fi/Bluetooth, mas **nao
instala drivers de GPU**. Consulte o manual do Debian antes de alterar drivers.
