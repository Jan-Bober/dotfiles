#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Cross-Platform Dotfiles, Packages, Zsh & Desktop Apps Bootstrap Installer
# Supports: Termux, Arch, Debian, Ubuntu/Pop!_OS, Fedora, openSUSE,
#           Alpine, Void, Gentoo, and macOS (Homebrew)
# Includes interactive app/package selection menu (whiptail / dialog / bash)
# ==============================================================================

REPO_URL="${DOTFILES_REPO_URL:-https://github.com/Jan-Bober/dotfiles.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"

log()  { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[ERR ]\033[0m %s\n' "$*" >&2; }

is_termux() {
  [[ -n "${PREFIX:-}" && -d "/data/data/com.termux" ]]
}

SUDO=""
if [[ "${EUID:-$(id -u)}" -ne 0 ]] && command -v sudo >/dev/null 2>&1; then
  SUDO="sudo"
fi

# ------------------------------------------------------------------------------
# Interactive App Choice Menu
# ------------------------------------------------------------------------------
APP_KEYS=(
  "zsh_core"
  "neovim"
  "htop"
  "btop"
  "kitty"
  "zathura"
  "mpv"
  "yt_dlp"
  "ffmpeg"
  "tailscale"
  "fastfetch"
  "neofetch"
  "vlc"
  "obs"
  "discord"
  "steam"
  "gimp"
  "libreoffice"
  "localsend"
  "zapzap"
  "signal"
  "spotify"
  "zen_browser"
  "fzf"
  "eza"
  "bat"
  "fd"
  "ripgrep"
  "zoxide"
  "starship"
  "gh"
  "nerdfont"
  "stow_dotfiles"
  "zsh_plugins"
  "termux_extras"
)

declare -A APP_LABELS=(
  ["zsh_core"]="Zsh + Git + GNU Stow + Curl + Unzip (Core)"
  ["neovim"]="Neovim (Text editor)"
  ["htop"]="htop (Interactive process viewer)"
  ["btop"]="btop / btop++ (System & GPU monitor)"
  ["kitty"]="Kitty (GPU-accelerated terminal)"
  ["zathura"]="Zathura (Minimalist vim-like PDF viewer)"
  ["mpv"]="mpv (Minimalist hardware-accelerated media player)"
  ["yt_dlp"]="yt-dlp (CLI video/audio downloader)"
  ["ffmpeg"]="ffmpeg (Audio/video media converter & tools)"
  ["tailscale"]="Tailscale (Mesh VPN & remote access)"
  ["fastfetch"]="fastfetch (Fast system info tool)"
  ["neofetch"]="neofetch (Classic system info tool)"
  ["vlc"]="VLC (Media player - Desktop)"
  ["obs"]="OBS Studio (Streaming & recording - Desktop)"
  ["discord"]="Discord (Chat & voice - Desktop)"
  ["steam"]="Steam (Gaming platform - Desktop)"
  ["gimp"]="GIMP (Image editor - Desktop)"
  ["libreoffice"]="LibreOffice (Office suite - Desktop)"
  ["localsend"]="LocalSend (Cross-platform LAN file sharing)"
  ["zapzap"]="ZapZap (WhatsApp desktop client - Desktop)"
  ["signal"]="Signal (Encrypted messenger - Desktop)"
  ["spotify"]="Spotify (Music client - Desktop)"
  ["zen_browser"]="Zen Browser (Firefox-based browser - Desktop)"
  ["fzf"]="fzf (Fuzzy finder)"
  ["eza"]="eza (Modern ls replacement)"
  ["bat"]="bat (Syntax-highlighted cat)"
  ["fd"]="fd (Fast find replacement)"
  ["ripgrep"]="ripgrep / rg (Fast grep replacement)"
  ["zoxide"]="zoxide (Smarter cd)"
  ["starship"]="Starship (Cross-shell prompt)"
  ["gh"]="GitHub CLI (gh)"
  ["nerdfont"]="JetBrainsMono Nerd Font"
  ["stow_dotfiles"]="Clone/Update Dotfiles & Link via GNU Stow"
  ["zsh_plugins"]="Pre-install Zsh Plugins & Set Default Shell"
  ["termux_extras"]="Termux Extra Keys (ESC/TAB/CTRL/Arrows)"
)

# Pre-selected by default (neofetch is OFF since fastfetch is ON; toggle either)
declare -A APP_SELECTED=(
  ["zsh_core"]=1
  ["neovim"]=1
  ["htop"]=1
  ["btop"]=1
  ["kitty"]=1
  ["zathura"]=1
  ["mpv"]=1
  ["yt_dlp"]=1
  ["ffmpeg"]=1
  ["tailscale"]=1
  ["fastfetch"]=1
  ["neofetch"]=0
  ["vlc"]=1
  ["obs"]=1
  ["discord"]=1
  ["steam"]=1
  ["gimp"]=1
  ["libreoffice"]=1
  ["localsend"]=1
  ["zapzap"]=1
  ["signal"]=1
  ["spotify"]=1
  ["zen_browser"]=1
  ["fzf"]=1
  ["eza"]=1
  ["bat"]=1
  ["fd"]=1
  ["ripgrep"]=1
  ["zoxide"]=1
  ["starship"]=1
  ["gh"]=1
  ["nerdfont"]=1
  ["stow_dotfiles"]=1
  ["zsh_plugins"]=1
  ["termux_extras"]=1
)

choose_apps() {
  if [[ "${INSTALL_ALL:-0}" == "1" ]]; then
    log "INSTALL_ALL=1 set; installing selected default components."
    return 0
  fi

  if [[ ! -t 0 && -r /dev/tty ]]; then
    exec </dev/tty
  fi

  if [[ ! -t 0 ]]; then
    warn "No interactive TTY detected; proceeding with default selections."
    return 0
  fi

  local tui_tool=""
  if command -v whiptail >/dev/null 2>&1; then
    tui_tool="whiptail"
  elif command -v dialog >/dev/null 2>&1; then
    tui_tool="dialog"
  fi

  if [[ -n "$tui_tool" ]]; then
    local checklist_args=()
    local key state
    for key in "${APP_KEYS[@]}"; do
      [[ "${APP_SELECTED[$key]}" -eq 1 ]] && state="ON" || state="OFF"
      checklist_args+=("$key" "${APP_LABELS[$key]}" "$state")
    done

    local choices
    if choices=$("$tui_tool" --title "Dotfiles & App Installer" \
      --checklist "Use SPACE to toggle apps, ENTER to confirm:" 28 84 20 \
      "${checklist_args[@]}" 3>&1 1>&2 2>&3); then
      for key in "${APP_KEYS[@]}"; do
        APP_SELECTED["$key"]=0
      done
      choices="${choices//\"/}"
      for key in $choices; do
        APP_SELECTED["$key"]=1
      done
      return 0
    else
      err "Installation cancelled by user."
      exit 0
    fi
  fi

  # Pure Bash interactive toggle menu (works everywhere, including fresh Termux)
  while true; do
    clear 2>/dev/null || printf '\n'
    printf '\033[1;36m==================================================================\033[0m\n'
    printf '\033[1;36m  Dotfiles & App Setup — Select Components to Install\033[0m\n'
    printf '\033[1;36m==================================================================\033[0m\n'
    local i=1 key mark
    for key in "${APP_KEYS[@]}"; do
      if [[ "${APP_SELECTED[$key]}" -eq 1 ]]; then
        mark="\033[1;32m[x]\033[0m"
      else
        mark="\033[1;31m[ ]\033[0m"
      fi
      printf "  %2d) %b %s\n" "$i" "$mark" "${APP_LABELS[$key]}"
      ((i++))
    done
    printf '\nCommands: [1-%d] toggle | [a] all | [n] none | [ENTER] start | [q] quit\n' "${#APP_KEYS[@]}"
    printf '> '
    local input
    read -r input

    case "$input" in
      "")
        break
        ;;
      a|A)
        for key in "${APP_KEYS[@]}"; do APP_SELECTED["$key"]=1; done
        ;;
      n|N)
        for key in "${APP_KEYS[@]}"; do APP_SELECTED["$key"]=0; done
        ;;
      q|Q)
        err "Installation cancelled."
        exit 0
        ;;
      *)
        local token idx target_key
        for token in $input; do
          if [[ "$token" =~ ^[0-9]+$ ]] && (( token >= 1 && token <= ${#APP_KEYS[@]} )); then
            idx=$((token - 1))
            target_key="${APP_KEYS[$idx]}"
            if [[ "${APP_SELECTED[$target_key]}" -eq 1 ]]; then
              APP_SELECTED["$target_key"]=0
            else
              APP_SELECTED["$target_key"]=1
            fi
          fi
        done
        ;;
    esac
  done
}

# ------------------------------------------------------------------------------
# Helpers: Flatpak Guarantee, Native Installers & Fallbacks
# ------------------------------------------------------------------------------
ensure_flatpak() {
  is_termux && return 1
  [[ "$(uname -s)" == "Darwin" ]] && return 1

  if ! command -v flatpak >/dev/null 2>&1; then
    log "Installing Flatpak..."
    if command -v pacman >/dev/null 2>&1; then
      $SUDO pacman -S --needed --noconfirm flatpak
    elif command -v apt-get >/dev/null 2>&1; then
      $SUDO apt-get install -y flatpak
    elif command -v dnf >/dev/null 2>&1; then
      $SUDO dnf install -y flatpak
    elif command -v zypper >/dev/null 2>&1; then
      $SUDO zypper install -y flatpak
    elif command -v apk >/dev/null 2>&1; then
      $SUDO apk add --no-cache flatpak
    elif command -v xbps-install >/dev/null 2>&1; then
      $SUDO xbps-install -Sy flatpak
    fi
  fi

  if command -v flatpak >/dev/null 2>&1; then
    flatpak remote-add --if-not-exists --user flathub https://flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 || true
    return 0
  fi
  return 1
}

install_starship_fallback() {
  command -v starship >/dev/null 2>&1 && return 0
  log "Installing Starship via official installer..."
  mkdir -p "$HOME/.local/bin"
  curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin"
}

install_yt_dlp_latest() {
  [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]] || return 0
  local bin_path="$HOME/.local/bin/yt-dlp"
  mkdir -p "$HOME/.local/bin"
  log "Installing latest yt-dlp binary to ~/.local/bin/yt-dlp..."
  curl -fL "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp" -o "$bin_path"
  chmod a+rx "$bin_path"
}

install_eza_fallback() {
  command -v eza >/dev/null 2>&1 && return 0
  warn "eza not found in standard repositories."
  if command -v cargo >/dev/null 2>&1; then
    log "Installing eza via cargo..."
    cargo install eza
  else
    warn "Install eza manually or add the deb.gierens.de repository on older Debian/Ubuntu."
  fi
}

install_fastfetch_fallback() {
  command -v fastfetch >/dev/null 2>&1 && return 0
  local arch deb_arch
  arch="$(uname -m)"
  case "$arch" in
    x86_64)  deb_arch="amd64" ;;
    aarch64) deb_arch="aarch64" ;;
    *) warn "No prebuilt fastfetch .deb for $arch"; return 0 ;;
  esac
  if command -v apt-get >/dev/null 2>&1; then
    log "Installing fastfetch from official GitHub release (.deb)..."
    local tmp_deb
    tmp_deb="$(mktemp --suffix=.deb)"
    curl -fL "https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-${deb_arch}.deb" -o "$tmp_deb"
    $SUDO apt-get install -y "$tmp_deb"
    rm -f "$tmp_deb"
  fi
}

install_tailscale() {
  [[ "${APP_SELECTED[tailscale]}" -eq 1 ]] || return 0
  is_termux && return 0

  if ! command -v tailscale >/dev/null 2>&1; then
    if [[ "$(uname -s)" == "Darwin" ]]; then
      brew install --cask tailscale
      return 0
    elif command -v pacman >/dev/null 2>&1; then
      log "Installing Tailscale via pacman..."
      $SUDO pacman -S --needed --noconfirm tailscale
    elif command -v dnf >/dev/null 2>&1; then
      log "Installing Tailscale via dnf..."
      $SUDO dnf install -y tailscale
    else
      log "Installing Tailscale via official Linux script..."
      curl -fsSL https://tailscale.com/install.sh | sh
    fi
  fi

  if command -v systemctl >/dev/null 2>&1; then
    $SUDO systemctl enable --now tailscaled >/dev/null 2>&1 || true
  fi
}

install_discord_deb() {
  command -v discord >/dev/null 2>&1 && return 0
  [[ "$(uname -m)" != "x86_64" ]] && return 1
  log "Installing Discord via official .deb package..."
  local tmp_deb
  tmp_deb="$(mktemp --suffix=.deb)"
  curl -fL "https://discord.com/api/download?platform=linux&format=deb" -o "$tmp_deb"
  $SUDO apt-get install -y "$tmp_deb" || $SUDO apt-get -f install -y
  rm -f "$tmp_deb"
}

install_signal_apt() {
  command -v signal-desktop >/dev/null 2>&1 && return 0
  [[ "$(uname -m)" != "x86_64" ]] && return 1
  log "Adding official Signal APT repository..."
  curl -fsSL https://updates.signal.org/desktop/apt/keys.asc | $SUDO gpg --dearmor --yes -o /usr/share/keyrings/signal-desktop-keyring.gpg
  printf 'deb [arch=amd64 signed-by=/usr/share/keyrings/signal-desktop-keyring.gpg] https://updates.signal.org/desktop/apt xenial main\n' \
    | $SUDO tee /etc/apt/sources.list.d/signal-xenial.list >/dev/null
  $SUDO apt-get update && $SUDO apt-get install -y signal-desktop
}

install_localsend_deb() {
  command -v localsend_app >/dev/null 2>&1 && return 0
  local arch deb_arch
  arch="$(uname -m)"
  case "$arch" in
    x86_64)  deb_arch="x86-64" ;;
    aarch64) deb_arch="arm-64" ;;
    *) return 1 ;;
  esac
  log "Installing LocalSend from official GitHub release (.deb)..."
  local url tmp_deb
  url="$(curl -fsSL https://api.github.com/repos/localsend/localsend/releases/latest \
    | grep -oE "https://[^\"]+-linux-${deb_arch}\.deb" | head -n 1 || true)"
  [[ -z "$url" ]] && return 1
  tmp_deb="$(mktemp --suffix=.deb)"
  curl -fL "$url" -o "$tmp_deb"
  $SUDO apt-get install -y "$tmp_deb" || $SUDO apt-get -f install -y
  rm -f "$tmp_deb"
}

install_zapzap_appimage() {
  local bin_path="$HOME/.local/bin/zapzap"
  [[ -x "$bin_path" ]] && return 0
  [[ "$(uname -m)" != "x86_64" ]] && return 1
  log "Installing ZapZap AppImage to ~/.local/bin/zapzap..."
  mkdir -p "$HOME/.local/bin"
  local url
  url="$(curl -fsSL https://api.github.com/repos/rafatosta/zapzap/releases/latest \
    | grep -oE 'https://[^"]+-x86_64\.AppImage' | head -n 1 || true)"
  if [[ -n "$url" ]]; then
    curl -fL "$url" -o "$bin_path"
    chmod +x "$bin_path"
    return 0
  fi
  return 1
}

install_desktop_apps() {
  if is_termux; then
    warn "Skipping GUI desktop apps on Termux."
    return 0
  fi

  # macOS via Homebrew Cask
  if [[ "$(uname -s)" == "Darwin" ]]; then
    [[ "${APP_SELECTED[vlc]}" -eq 1 ]]         && brew install --cask vlc
    [[ "${APP_SELECTED[obs]}" -eq 1 ]]         && brew install --cask obs
    [[ "${APP_SELECTED[discord]}" -eq 1 ]]     && brew install --cask discord
    [[ "${APP_SELECTED[steam]}" -eq 1 ]]       && brew install --cask steam
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && brew install --cask gimp
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && brew install --cask libreoffice
    [[ "${APP_SELECTED[localsend]}" -eq 1 ]]   && brew install --cask localsend
    [[ "${APP_SELECTED[signal]}" -eq 1 ]]      && brew install --cask signal
    [[ "${APP_SELECTED[spotify]}" -eq 1 ]]     && brew install --cask spotify
    [[ "${APP_SELECTED[zen_browser]}" -eq 1 ]] && brew install --cask zen-browser
    return 0
  fi

  # Arch Linux (pacman + AUR helper first; Flatpak only as fallback)
  if command -v pacman >/dev/null 2>&1; then
    local aur_helper=""
    command -v yay >/dev/null 2>&1 && aur_helper="yay"
    command -v paru >/dev/null 2>&1 && aur_helper="paru"

    local repo_pkgs=()
    [[ "${APP_SELECTED[vlc]}" -eq 1 ]]         && repo_pkgs+=(vlc)
    [[ "${APP_SELECTED[obs]}" -eq 1 ]]         && repo_pkgs+=(obs-studio)
    [[ "${APP_SELECTED[steam]}" -eq 1 ]]       && repo_pkgs+=(steam)
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && repo_pkgs+=(gimp)
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && repo_pkgs+=(libreoffice-fresh)
    if [[ ${#repo_pkgs[@]} -gt 0 ]]; then
      $SUDO pacman -S --needed --noconfirm "${repo_pkgs[@]}"
    fi

    if [[ "${APP_SELECTED[discord]}" -eq 1 ]]; then
      if pacman -Si discord >/dev/null 2>&1; then
        $SUDO pacman -S --needed --noconfirm discord
      elif [[ -n "$aur_helper" ]]; then
        "$aur_helper" -S --needed --noconfirm discord
      elif ensure_flatpak; then
        flatpak install -y --user flathub com.discordapp.Discord
      fi
    fi

    if [[ "${APP_SELECTED[signal]}" -eq 1 ]]; then
      if pacman -Si signal-desktop >/dev/null 2>&1; then
        $SUDO pacman -S --needed --noconfirm signal-desktop
      elif [[ -n "$aur_helper" ]]; then
        "$aur_helper" -S --needed --noconfirm signal-desktop
      elif ensure_flatpak; then
        flatpak install -y --user flathub org.signal.Signal
      fi
    fi

    if [[ "${APP_SELECTED[localsend]}" -eq 1 ]]; then
      if [[ -n "$aur_helper" ]]; then
        "$aur_helper" -S --needed --noconfirm localsend-bin || "$aur_helper" -S --needed --noconfirm localsend
      elif ensure_flatpak; then
        flatpak install -y --user flathub org.localsend.localsend_app
      fi
    fi

    if [[ "${APP_SELECTED[zapzap]}" -eq 1 ]]; then
      if [[ -n "$aur_helper" ]]; then
        "$aur_helper" -S --needed --noconfirm zapzap-bin || "$aur_helper" -S --needed --noconfirm zapzap
      elif ! install_zapzap_appimage && ensure_flatpak; then
        flatpak install -y --user flathub com.rtosta.zapzap
      fi
    fi

    if [[ "${APP_SELECTED[spotify]}" -eq 1 ]]; then
      if [[ -n "$aur_helper" ]]; then
        "$aur_helper" -S --needed --noconfirm spotify
      elif pacman -Si spotify-launcher >/dev/null 2>&1; then
        $SUDO pacman -S --needed --noconfirm spotify-launcher
      elif ensure_flatpak; then
        flatpak install -y --user flathub com.spotify.Client
      fi
    fi

    if [[ "${APP_SELECTED[zen_browser]}" -eq 1 ]]; then
      if [[ -n "$aur_helper" ]]; then
        "$aur_helper" -S --needed --noconfirm zen-browser-bin
      else
        log "Installing Zen Browser via official Linux installer..."
        curl -fsSL https://github.com/zen-browser/updates-server/raw/refs/heads/main/install.sh | bash
      fi
    fi
    return 0
  fi

  # Debian / Ubuntu / Pop!_OS (APT & official .debs first; Flatpak only if no native path)
  if command -v apt-get >/dev/null 2>&1; then
    local apt_pkgs=()
    [[ "${APP_SELECTED[vlc]}" -eq 1 ]]         && apt_pkgs+=(vlc)
    [[ "${APP_SELECTED[obs]}" -eq 1 ]]         && apt_pkgs+=(obs-studio)
    [[ "${APP_SELECTED[steam]}" -eq 1 ]]       && apt_pkgs+=(steam)
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && apt_pkgs+=(gimp)
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && apt_pkgs+=(libreoffice)
    if [[ ${#apt_pkgs[@]} -gt 0 ]]; then
      $SUDO apt-get install -y "${apt_pkgs[@]}" || warn "Some APT desktop packages may need multiverse/universe enabled."
    fi

    if [[ "${APP_SELECTED[discord]}" -eq 1 ]]; then
      install_discord_deb || {
        ensure_flatpak && flatpak install -y --user flathub com.discordapp.Discord
      }
    fi

    if [[ "${APP_SELECTED[signal]}" -eq 1 ]]; then
      install_signal_apt || {
        ensure_flatpak && flatpak install -y --user flathub org.signal.Signal
      }
    fi

    if [[ "${APP_SELECTED[localsend]}" -eq 1 ]]; then
      install_localsend_deb || {
        ensure_flatpak && flatpak install -y --user flathub org.localsend.localsend_app
      }
    fi

    if [[ "${APP_SELECTED[zapzap]}" -eq 1 ]]; then
      install_zapzap_appimage || {
        ensure_flatpak && flatpak install -y --user flathub com.rtosta.zapzap
      }
    fi

    if [[ "${APP_SELECTED[spotify]}" -eq 1 ]]; then
      log "Adding official Spotify APT repository..."
      curl -fsSL https://download.spotify.com/debian/pubkey_C85668DF69375001.gpg | $SUDO gpg --dearmor --yes -o /etc/apt/trusted.gpg.d/spotify.gpg
      echo "deb https://repository.spotify.com stable non-free" | $SUDO tee /etc/apt/sources.list.d/spotify.list >/dev/null
      $SUDO apt-get update && $SUDO apt-get install -y spotify-client || {
        ensure_flatpak && flatpak install -y --user flathub com.spotify.Client
      }
    fi

    if [[ "${APP_SELECTED[zen_browser]}" -eq 1 ]]; then
      log "Installing Zen Browser via official Linux installer..."
      curl -fsSL https://github.com/zen-browser/updates-server/raw/refs/heads/main/install.sh | bash
    fi
    return 0
  fi

  # Fedora / RHEL / openSUSE / Alpine / Void / Gentoo (native packages first)
  if command -v dnf >/dev/null 2>&1; then
    local dnf_pkgs=()
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && dnf_pkgs+=(gimp)
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && dnf_pkgs+=(libreoffice)
    [[ ${#dnf_pkgs[@]} -gt 0 ]] && $SUDO dnf install -y "${dnf_pkgs[@]}"

    if [[ "${APP_SELECTED[vlc]}" -eq 1 ]]; then
      if dnf info vlc >/dev/null 2>&1; then $SUDO dnf install -y vlc
      elif ensure_flatpak; then flatpak install -y --user flathub org.videolan.VLC; fi
    fi
    if [[ "${APP_SELECTED[obs]}" -eq 1 ]]; then
      if dnf info obs-studio >/dev/null 2>&1; then $SUDO dnf install -y obs-studio
      elif ensure_flatpak; then flatpak install -y --user flathub com.obsproject.Studio; fi
    fi
    if [[ "${APP_SELECTED[steam]}" -eq 1 ]]; then
      if dnf info steam >/dev/null 2>&1; then $SUDO dnf install -y steam
      elif ensure_flatpak; then flatpak install -y --user flathub com.valvesoftware.Steam; fi
    fi
    if [[ "${APP_SELECTED[discord]}" -eq 1 ]] && ensure_flatpak; then
      flatpak install -y --user flathub com.discordapp.Discord
    fi
    if [[ "${APP_SELECTED[signal]}" -eq 1 ]] && ensure_flatpak; then
      flatpak install -y --user flathub org.signal.Signal
    fi
    if [[ "${APP_SELECTED[localsend]}" -eq 1 ]] && ensure_flatpak; then
      flatpak install -y --user flathub org.localsend.localsend_app
    fi
    if [[ "${APP_SELECTED[zapzap]}" -eq 1 ]]; then
      install_zapzap_appimage || { ensure_flatpak && flatpak install -y --user flathub com.rtosta.zapzap; }
    fi
    if [[ "${APP_SELECTED[spotify]}" -eq 1 ]] && ensure_flatpak; then
      flatpak install -y --user flathub com.spotify.Client
    fi
    if [[ "${APP_SELECTED[zen_browser]}" -eq 1 ]]; then
      curl -fsSL https://github.com/zen-browser/updates-server/raw/refs/heads/main/install.sh | bash
    fi
    return 0
  fi

  if command -v zypper >/dev/null 2>&1; then
    local z_pkgs=()
    [[ "${APP_SELECTED[vlc]}" -eq 1 ]]         && z_pkgs+=(vlc)
    [[ "${APP_SELECTED[obs]}" -eq 1 ]]         && z_pkgs+=(obs-studio)
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && z_pkgs+=(gimp)
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && z_pkgs+=(libreoffice)
    [[ ${#z_pkgs[@]} -gt 0 ]] && $SUDO zypper install -y "${z_pkgs[@]}"
    [[ "${APP_SELECTED[zen_browser]}" -eq 1 ]] && curl -fsSL https://github.com/zen-browser/updates-server/raw/refs/heads/main/install.sh | bash
    return 0
  fi

  if command -v apk >/dev/null 2>&1; then
    local a_pkgs=()
    [[ "${APP_SELECTED[vlc]}" -eq 1 ]]         && a_pkgs+=(vlc)
    [[ "${APP_SELECTED[obs]}" -eq 1 ]]         && a_pkgs+=(obs-studio)
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && a_pkgs+=(gimp)
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && a_pkgs+=(libreoffice)
    [[ ${#a_pkgs[@]} -gt 0 ]] && $SUDO apk add --no-cache "${a_pkgs[@]}"
    return 0
  fi

  if command -v xbps-install >/dev/null 2>&1; then
    local x_pkgs=()
    [[ "${APP_SELECTED[vlc]}" -eq 1 ]]         && x_pkgs+=(vlc)
    [[ "${APP_SELECTED[obs]}" -eq 1 ]]         && x_pkgs+=(obs-studio)
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && x_pkgs+=(gimp)
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && x_pkgs+=(libreoffice)
    [[ ${#x_pkgs[@]} -gt 0 ]] && $SUDO xbps-install -S "${x_pkgs[@]}"
    return 0
  fi

  if command -v emerge >/dev/null 2>&1; then
    local g_pkgs=()
    [[ "${APP_SELECTED[vlc]}" -eq 1 ]]         && g_pkgs+=(media-video/vlc)
    [[ "${APP_SELECTED[obs]}" -eq 1 ]]         && g_pkgs+=(media-video/obs-studio)
    [[ "${APP_SELECTED[gimp]}" -eq 1 ]]        && g_pkgs+=(media-gfx/gimp)
    [[ "${APP_SELECTED[libreoffice]}" -eq 1 ]] && g_pkgs+=(app-office/libreoffice)
    [[ ${#g_pkgs[@]} -gt 0 ]] && $SUDO emerge --ask=n "${g_pkgs[@]}"
    return 0
  fi
}

install_nerd_font() {
  [[ "${APP_SELECTED[nerdfont]}" -eq 1 ]] || return 0
  local tmp_dir font_url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip"

  if is_termux; then
    if [[ -s "$HOME/.termux/font.ttf" ]]; then
      log "Termux Nerd Font already present at ~/.termux/font.ttf"
      return 0
    fi
    log "Installing JetBrainsMono Nerd Font for Termux..."
    tmp_dir="$PREFIX/tmp/nerdfont"
    mkdir -p "$HOME/.termux" "$tmp_dir"
    curl -fL "$font_url" -o "$tmp_dir/JetBrainsMono.zip"
    unzip -o "$tmp_dir/JetBrainsMono.zip" -d "$tmp_dir" >/dev/null
    cp "$tmp_dir/JetBrainsMonoNerdFont-Regular.ttf" "$HOME/.termux/font.ttf"
    rm -rf "$tmp_dir"
    command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings || true
  else
    local font_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMonoNerdFont"
    if [[ -d "$font_dir" ]] && ls "$font_dir"/*.ttf >/dev/null 2>&1; then
      log "JetBrainsMono Nerd Font already installed in $font_dir"
      return 0
    fi
    log "Installing JetBrainsMono Nerd Font to $font_dir..."
    tmp_dir="$(mktemp -d)"
    mkdir -p "$font_dir"
    curl -fL "$font_url" -o "$tmp_dir/JetBrainsMono.zip"
    unzip -o "$tmp_dir/JetBrainsMono.zip" -d "$tmp_dir" >/dev/null
    cp "$tmp_dir"/*.ttf "$font_dir/"
    rm -rf "$tmp_dir"
    command -v fc-cache >/dev/null 2>&1 && fc-cache -fv "$font_dir" >/dev/null || true
  fi
}

# ------------------------------------------------------------------------------
# 1. Native Package Installation by OS / Distro / Package Manager
# ------------------------------------------------------------------------------
install_packages() {
  local pkgs=()

  # Termux (Android)
  if is_termux; then
    log "Detected Termux"
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip termux-tools)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[eza]}" -eq 1 ]]       && pkgs+=(eza)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[starship]}" -eq 1 ]]  && pkgs+=(starship)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(gh)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      pkg update -y && pkg upgrade -y
      pkg install -y "${pkgs[@]}"
    fi
    return 0
  fi

  # macOS (Homebrew)
  if [[ "$(uname -s)" == "Darwin" ]]; then
    log "Detected macOS"
    if ! command -v brew >/dev/null 2>&1; then
      err "Homebrew is not installed. Install it from https://brew.sh first."
      exit 1
    fi
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(--cask kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(zathura zathura-pdf-mupdf)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[eza]}" -eq 1 ]]       && pkgs+=(eza)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[starship]}" -eq 1 ]]  && pkgs+=(starship)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(gh)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      brew update
      brew install "${pkgs[@]}"
    fi
    return 0
  fi

  local distro_id="" distro_like=""
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    distro_id="${ID:-}"
    distro_like="${ID_LIKE:-}"
  fi

  # Arch Linux & derivatives
  if command -v pacman >/dev/null 2>&1; then
    log "Detected Arch-based distro ($distro_id)"
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(zathura zathura-pdf-mupdf)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[eza]}" -eq 1 ]]       && pkgs+=(eza)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[starship]}" -eq 1 ]]  && pkgs+=(starship)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(github-cli)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      $SUDO pacman -Syu --needed --noconfirm "${pkgs[@]}"
    fi
    return 0
  fi

  # Ubuntu & Debian derivatives (Pop!_OS)
  if command -v apt-get >/dev/null 2>&1; then
    log "Detected Debian/Ubuntu-based distro ($distro_id)"
    $SUDO apt-get update
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip fontconfig gpg)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(zathura zathura-pdf-poppler)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd-find)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(gh)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      $SUDO apt-get install -y "${pkgs[@]}"
    fi

    install_yt_dlp_latest

    if [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]]; then
      if apt-cache show fastfetch >/dev/null 2>&1; then
        $SUDO apt-get install -y fastfetch
      else
        install_fastfetch_fallback
      fi
    fi

    if [[ "${APP_SELECTED[eza]}" -eq 1 ]]; then
      if apt-cache show eza >/dev/null 2>&1; then
        $SUDO apt-get install -y eza
      else
        install_eza_fallback
      fi
    fi

    if [[ "${APP_SELECTED[starship]}" -eq 1 ]]; then
      if apt-cache show starship >/dev/null 2>&1; then
        $SUDO apt-get install -y starship
      else
        install_starship_fallback
      fi
    fi
    return 0
  fi

  # Fedora, RHEL, Rocky, AlmaLinux, Nobara
  if command -v dnf >/dev/null 2>&1; then
    log "Detected Fedora/RHEL-based distro ($distro_id)"
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip fontconfig)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(zathura zathura-pdf-poppler)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd-find)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(gh)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      $SUDO dnf install -y "${pkgs[@]}"
    fi

    if [[ "${APP_SELECTED[eza]}" -eq 1 ]]; then
      if dnf info eza >/dev/null 2>&1; then
        $SUDO dnf install -y eza
      else
        install_eza_fallback
      fi
    fi

    if [[ "${APP_SELECTED[starship]}" -eq 1 ]]; then
      if dnf info starship >/dev/null 2>&1; then
        $SUDO dnf install -y starship
      else
        install_starship_fallback
      fi
    fi
    return 0
  fi

  # openSUSE
  if command -v zypper >/dev/null 2>&1; then
    log "Detected openSUSE ($distro_id)"
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip fontconfig)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(zathura zathura-plugin-pdf-mupdf)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[eza]}" -eq 1 ]]       && pkgs+=(eza)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[starship]}" -eq 1 ]]  && pkgs+=(starship)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(gh)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      $SUDO zypper refresh
      $SUDO zypper install -y "${pkgs[@]}"
    fi
    return 0
  fi

  # Alpine Linux
  if command -v apk >/dev/null 2>&1; then
    log "Detected Alpine Linux"
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip fontconfig)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(zathura zathura-pdf-mupdf)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[eza]}" -eq 1 ]]       && pkgs+=(eza)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[starship]}" -eq 1 ]]  && pkgs+=(starship)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(github-cli)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      $SUDO apk update
      $SUDO apk add --no-cache "${pkgs[@]}"
    fi
    return 0
  fi

  # Void Linux
  if command -v xbps-install >/dev/null 2>&1; then
    log "Detected Void Linux"
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(zsh git stow curl unzip fontconfig)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(zathura zathura-pdf-mupdf)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(fzf)
    [[ "${APP_SELECTED[eza]}" -eq 1 ]]       && pkgs+=(eza)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(fd)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(zoxide)
    [[ "${APP_SELECTED[starship]}" -eq 1 ]]  && pkgs+=(starship)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(github-cli)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      $SUDO xbps-install -Syu "${pkgs[@]}"
    fi
    return 0
  fi

  # Gentoo Linux
  if command -v emerge >/dev/null 2>&1; then
    log "Detected Gentoo Linux"
    [[ "${APP_SELECTED[zsh_core]}" -eq 1 ]]  && pkgs+=(app-shells/zsh dev-vcs/git app-admin/stow net-misc/curl app-arch/unzip)
    [[ "${APP_SELECTED[neovim]}" -eq 1 ]]    && pkgs+=(app-editors/neovim)
    [[ "${APP_SELECTED[htop]}" -eq 1 ]]      && pkgs+=(sys-process/htop)
    [[ "${APP_SELECTED[btop]}" -eq 1 ]]      && pkgs+=(sys-process/btop)
    [[ "${APP_SELECTED[kitty]}" -eq 1 ]]     && pkgs+=(x11-terms/kitty)
    [[ "${APP_SELECTED[zathura]}" -eq 1 ]]   && pkgs+=(app-text/zathura app-text/zathura-pdf-mupdf)
    [[ "${APP_SELECTED[mpv]}" -eq 1 ]]       && pkgs+=(media-video/mpv)
    [[ "${APP_SELECTED[yt_dlp]}" -eq 1 ]]    && pkgs+=(net-misc/yt-dlp)
    [[ "${APP_SELECTED[ffmpeg]}" -eq 1 ]]    && pkgs+=(media-video/ffmpeg)
    [[ "${APP_SELECTED[fastfetch]}" -eq 1 ]] && pkgs+=(app-misc/fastfetch)
    [[ "${APP_SELECTED[neofetch]}" -eq 1 ]]  && pkgs+=(app-misc/neofetch)
    [[ "${APP_SELECTED[fzf]}" -eq 1 ]]       && pkgs+=(app-shells/fzf)
    [[ "${APP_SELECTED[eza]}" -eq 1 ]]       && pkgs+=(sys-apps/eza)
    [[ "${APP_SELECTED[bat]}" -eq 1 ]]       && pkgs+=(sys-apps/bat)
    [[ "${APP_SELECTED[fd]}" -eq 1 ]]        && pkgs+=(sys-apps/fd)
    [[ "${APP_SELECTED[ripgrep]}" -eq 1 ]]   && pkgs+=(sys-apps/ripgrep)
    [[ "${APP_SELECTED[zoxide]}" -eq 1 ]]    && pkgs+=(app-shells/zoxide)
    [[ "${APP_SELECTED[starship]}" -eq 1 ]]  && pkgs+=(app-shells/starship)
    [[ "${APP_SELECTED[gh]}" -eq 1 ]]        && pkgs+=(dev-util/github-cli)

    if [[ ${#pkgs[@]} -gt 0 ]]; then
      $SUDO emerge --ask=n "${pkgs[@]}"
    fi
    return 0
  fi

  err "Unsupported OS or package manager. Please install packages manually."
  exit 1
}

# ------------------------------------------------------------------------------
# 2. Debian/Ubuntu Binary Name Shims (batcat -> bat, fdfind -> fd)
# ------------------------------------------------------------------------------
setup_cli_shims() {
  mkdir -p "$HOME/.local/bin"

  if ! command -v bat >/dev/null 2>&1 && command -v batcat >/dev/null 2>&1; then
    log "Creating symlink: ~/.local/bin/bat -> $(command -v batcat)"
    ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
  fi

  if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
    log "Creating symlink: ~/.local/bin/fd -> $(command -v fdfind)"
    ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
  fi
}

# ------------------------------------------------------------------------------
# 3. Clone or Update Dotfiles Repository & Apply GNU Stow Symlinks
# ------------------------------------------------------------------------------
setup_dotfiles_stow() {
  [[ "${APP_SELECTED[stow_dotfiles]}" -eq 1 ]] || return 0

  if [[ -d "$DOTFILES_DIR/.git" ]]; then
    log "Updating existing dotfiles repo in $DOTFILES_DIR..."
    git -C "$DOTFILES_DIR" pull --ff-only || warn "Could not fast-forward pull; continuing with local copy."
  else
    log "Cloning dotfiles repository into $DOTFILES_DIR..."
    git clone "$REPO_URL" "$DOTFILES_DIR"
  fi

  mkdir -p "$HOME/.config/zsh" "$HOME/.config/nvim" "$HOME/.cache" "$HOME/.local/bin" "$HOME/.local/share" "$HOME/.local/state"

  local backup_dir="$HOME/.dotfiles_backup_$(date +%Y%m%d_%H%M%S)"
  local backed_up=0
  local target_file
  for target_file in \
    "$HOME/.zshenv" \
    "$HOME/.config/zsh/.zshenv" \
    "$HOME/.config/zsh/.zshrc" \
    "$HOME/.config/zsh/aliases.zsh" \
    "$HOME/.config/zsh/bindings.zsh" \
    "$HOME/.config/zsh/fzf.zsh" \
    "$HOME/.config/zsh/plugins.zsh" \
    "$HOME/.config/zsh/prompt.zsh" \
    "$HOME/.config/zsh/starship.toml" \
    "$HOME/.config/zsh/theme.zsh"; do
    if [[ -e "$target_file" && ! -L "$target_file" ]]; then
      mkdir -p "$backup_dir"
      mv "$target_file" "$backup_dir/"
      backed_up=1
    fi
  done

  if [[ "$backed_up" -eq 1 ]]; then
    warn "Backed up conflicting pre-existing config files to $backup_dir"
  fi

  local pkg
  for pkg in zsh btop kitty zathura mpv theme; do
    if [[ -d "$DOTFILES_DIR/$pkg" ]]; then
      if [[ -e "$HOME/.config/$pkg" && ! -L "$HOME/.config/$pkg" ]]; then
        mkdir -p "$backup_dir"
        mv "$HOME/.config/$pkg" "$backup_dir/${pkg}_config"
        warn "Backed up existing ~/.config/$pkg to $backup_dir/${pkg}_config"
      fi
      log "Linking '$pkg' package via GNU Stow..."
      stow -R -v -d "$DOTFILES_DIR" -t "$HOME" "$pkg"
    fi
  done

  if [[ -d "$DOTFILES_DIR/nvim/.config/nvim" ]] && \
     find "$DOTFILES_DIR/nvim/.config/nvim" -mindepth 1 ! -name '.gitkeep' | grep -q .; then
    log "Linking 'nvim' package via GNU Stow..."
    stow -R -v -d "$DOTFILES_DIR" -t "$HOME" nvim
  else
    log "Skipping 'nvim' Stow link (scaffold only; add your PC config first)."
  fi

  if [[ -d "$DOTFILES_DIR/zen" ]]; then
    local zen_prof
    zen_prof="$(find "$HOME/.var/app/app.zen_browser.zen/.zen" "$HOME/.zen" -maxdepth 1 -type d -name "*Default*" 2>/dev/null | head -n 1 || true)"
    if [[ -n "$zen_prof" ]]; then
      log "Linking Zen profile files into $zen_prof..."
      [[ -f "$DOTFILES_DIR/zen/user.js" ]] && ln -sf "$DOTFILES_DIR/zen/user.js" "$zen_prof/user.js"
      [[ -f "$DOTFILES_DIR/zen/zen-themes.json" ]] && ln -sf "$DOTFILES_DIR/zen/zen-themes.json" "$zen_prof/zen-themes.json"
    fi

    if [[ -f "$DOTFILES_DIR/zen/policies.json" ]] && ! is_termux && [[ "$(uname -s)" == "Linux" ]]; then
      $SUDO mkdir -p /etc/firefox/policies
      $SUDO ln -sf "$DOTFILES_DIR/zen/policies.json" /etc/firefox/policies/policies.json
      if command -v flatpak >/dev/null 2>&1; then
        flatpak override --user --filesystem=/etc/firefox/policies:ro app.zen_browser.zen >/dev/null 2>&1 || true
      fi
    fi
  fi

  # Start every app on the same scheme (kitty, btop, zathura, nvim, starship, fzf, GTK, Zen).
  # Needs python3; `theme init` wires GTK/Zen once, `theme set` writes the generated colors.
  if [[ -x "$HOME/.local/bin/theme" ]] && command -v python3 >/dev/null 2>&1; then
    log "Applying default theme (gruvbox-dark-medium)..."
    "$HOME/.local/bin/theme" init || warn "theme init failed; run 'theme doctor' later."
    "$HOME/.local/bin/theme" set gruvbox-dark-medium --no-reload || warn "theme set failed; run 'theme doctor' later."
  fi
}

# ------------------------------------------------------------------------------
# 4. Pre-Install Zsh Plugins & Set Default Shell
# ------------------------------------------------------------------------------
setup_zsh_environment() {
  [[ "${APP_SELECTED[zsh_plugins]}" -eq 1 ]] || return 0

  local zdotdir="$HOME/.config/zsh"
  local zplugindir="$zdotdir/plugins"
  mkdir -p "$zplugindir"

  local repo plugin_name plugin_dir
  for repo in \
    "zsh-users/zsh-autosuggestions" \
    "zsh-users/zsh-history-substring-search" \
    "zdharma-continuum/fast-syntax-highlighting"; do
    plugin_name="${repo##*/}"
    plugin_dir="$zplugindir/$plugin_name"
    if [[ ! -d "$plugin_dir" ]]; then
      log "Cloning Zsh plugin: $plugin_name..."
      git clone --depth=1 "https://github.com/${repo}.git" "$plugin_dir"
    else
      log "Updating Zsh plugin: $plugin_name..."
      git -C "$plugin_dir" pull --ff-only || true
    fi
  done

  if command -v zsh >/dev/null 2>&1; then
    local zsh_path
    zsh_path="$(command -v zsh)"
    if [[ "${SHELL:-}" != "$zsh_path" ]]; then
      log "Setting default login shell to $zsh_path..."
      if is_termux; then
        chsh -s zsh
      else
        $SUDO chsh -s "$zsh_path" "${USER:-$(whoami)}" || warn "Run 'chsh -s $zsh_path' manually."
      fi
    fi
  fi
}

# ------------------------------------------------------------------------------
# 5. Termux-Specific Extra Keys
# ------------------------------------------------------------------------------
setup_termux_extras() {
  [[ "${APP_SELECTED[termux_extras]}" -eq 1 ]] || return 0
  is_termux || return 0

  mkdir -p "$HOME/.termux"
  if [[ ! -f "$HOME/.termux/termux.properties" ]]; then
    log "Creating Termux extra-keys configuration (~/.termux/termux.properties)..."
    cat << 'EOF' > "$HOME/.termux/termux.properties"
extra-keys = [ \
 ['ESC','/','-','HOME','UP','END','PGUP'], \
 ['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN'] \
]
EOF
    command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings || true
  fi
}

# ------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------
main() {
  choose_apps
  install_packages
  ensure_flatpak || true
  install_tailscale
  install_desktop_apps
  setup_cli_shims
  install_nerd_font
  setup_dotfiles_stow
  setup_zsh_environment
  setup_termux_extras

  log "Bootstrap complete!"
  printf '  • ZDOTDIR:         %s\n' "$HOME/.config/zsh"
  printf '  • STARSHIP_CONFIG: %s\n' "$HOME/.config/zsh/starship.toml"
  printf '  • Dotfiles repo:   %s\n' "$DOTFILES_DIR"
  printf '\nRun \033[1;32mexec zsh\033[0m to start your configured Zsh environment immediately.\n'
}

main "$@"
