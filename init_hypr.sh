#!/bin/bash

# ==================================================================================
# SCRIPT DE CONFIGURAÇÃO - VERSÃO PARA DOTFILES EXISTENTES NO GITHUB
# ==================================================================================

# --- CONFIGURAÇÃO DO USUÁRIO ---
# !!! IMPORTANTE !!!
# Substitua a URL abaixo pela URL do seu repositório de dotfiles.
DOTFILES_REPO="https://github.com/Nerqs/dotfiles.git"


# --- CORES PARA O OUTPUT ---
GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
NC="\033[0m" # No Color

log() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[AVISO]${NC} $1"
}

error() {
    echo -e "${RED}[ERRO]${NC} $1"
}

# --- VERIFICAÇÃO INICIAL ---
if [[ "$DOTFILES_REPO" == "https://github.com/seu-usuario/seu-repositorio-dotfiles.git" ]]; then
    error "Você não atualizou a variável DOTFILES_REPO no script."
    error "Por favor, edite o script e adicione a URL correta do seu repositório GitHub."
    exit 1
fi

# --- ATUALIZAÇÃO DO SISTEMA E DEPENDÊNCIAS BÁSICAS ---
log "Atualizando o sistema e instalando dependências básicas (git, base-devel)..."
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm git base-devel

# --- INSTALAÇÃO DO YAY (AUR HELPER) ---
if ! command -v yay &> /dev/null; then
    log "Instalando o AUR Helper 'yay'..."
    git clone https://aur.archlinux.org/yay.git /tmp/yay
    (cd /tmp/yay && makepkg -si --noconfirm)
    rm -rf /tmp/yay
else
    log "'yay' já está instalado."
fi

# --- INSTALAÇÃO DE PACOTES (Pacman e AUR) ---
log "Instalando todos os pacotes de dependência..."

PACKAGES=(
    # --- Ambiente Gráfico e Utilitários ---
    "waybar"
    "rofi"
    "swaync"         # Centro de notificações
    "foot"           # Terminal
    "kitty"
    "dolphin"
    "networkmanager"
    "stow"           # Gerenciador de dotfiles
    "xdg-desktop-portal-hyprland" # Portal ainda é necessário para Hyprland
    "waypaper"

    "fcitx5" "fcitx5-gtk" "fcitx5-qt" "fcitx5-configtool" # Método de input

    # --- Utilitários de Linha de Comando ---
    "atuin" "btop" "eza" "fd" "ripgrep" "fzf" "thefuck" "zoxide" "net-tools" "tree-sitter-cli"

    # --- Shell e Fontes ---
    "fish" "noto-fonts-emoji" "nerd-fonts"

    # --- Desenvolvimento e Editores ---
    "neovim" "code" "npm" "go" "rustup"

    # --- Navegadores e Outros ---
    "google-chrome"

    # --- Utilitários ---
    "gnome-calculator" "gnome-calendar"
)

yay -S --needed --noconfirm ${PACKAGES[@]}

# --- CLONE DO REPOSITÓRIO DE DOTFILES ---
if [ -d "$HOME/dotfiles" ]; then
    warn "O diretório ~/dotfiles já existe. Pulando o clone."
    warn "Garantindo que o repositório está atualizado..."
    (cd ~/dotfiles && git pull)
else
    log "Baixando seus dotfiles de $DOTFILES_REPO..."
    git clone "$DOTFILES_REPO" "$HOME/dotfiles"
fi


# --- APLICANDO CONFIGURAÇÕES COM STOW ---
log "Aplicando suas configurações com 'stow' a partir de ~/dotfiles..."
if [ -d "$HOME/dotfiles" ]; then
    cd ~/dotfiles
    # A lista de stow foi baseada nos comandos encontrados no seu histórico.
    # Se os nomes das pastas no seu repo forem diferentes, ajuste aqui.
    warn "Tentando aplicar stow para: hypr, waybar, starship, kitty, etc."
    warn "Se algum der erro, verifique se o nome da pasta existe no seu repositório."
    
    # Adicionando um loop para mais robustez
    for dir in hypr waybar starship kitty rofi btop swaync yazi fish; do
        if [ -d "$dir" ]; then
            log "Aplicando stow para '$dir'..."
            stow "$dir"
        else
            warn "Diretório '$dir' não encontrado em ~/dotfiles. Pulando stow."
        fi
    done

    log "Symlinks criados com sucesso."
else
    error "O diretório ~/dotfiles não foi encontrado. Falha ao aplicar o stow."
    exit 1
fi

# --- HABILITANDO SERVIÇOS DO SYSTEMD ---
log "Habilitando serviços essenciais (NetworkManager, sshd)..."
sudo systemctl enable --now NetworkManager
sudo systemctl enable --now sshd.service

# --- CRIA ARQUIVOS NESCESSÁRIOS
log "Criando arquivos necessários..."

# --- PASSOS FINAIS ---
log "Configuração principal concluída!"
warn "Ações manuais recomendadas:"
warn "1. Se ainda não o fez, defina o Fish como shell padrão: chsh -s /usr/bin/fish"
warn "2. Reinicie o sistema para que todas as alterações tenham efeito."


# Editar depois
read -p "Enter your Git username: " git_username
read -p "Enter your Git email: " git_email
git config --global user.name "$git_username"
git config --global user.email "$git_email"

# GENERATE SSH KEY AND COPY TO CLIPBOARD FOR GITHUB
ssh-keygen -t rsa -C "$git_email"
echo "Copying SSH key to clipboard. Please add it to your GitHub account."
cat ~/.ssh/id_rsa.pub | wl-copy
echo "Please add the copied SSH key to your GitHub account:"
echo "Hold Ctrl (or Command) and click the link below to open it in your browser:"
printf '\e]8;;https://github.com/settings/ssh/new\e\\https://github.com/settings/ssh/new\e]8;;\e\\n'

# Wait for user to confirm they have added the SSH key or Escape to exit
read -n 1 -s -r -p "Press any key to continue after adding the SSH key, or press Escape to exit..."
if [[ $REPLY == $'\e' ]]; then
    echo
    echo "Exiting script."
    exit 1
fi
