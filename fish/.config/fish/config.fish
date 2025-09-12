# Aliases
# alias cd z
alias fzftop 'ps aux | \
    fzf --multi --reverse --bind '\''ctrl-r:reload(ps aux)'\'' --header='\''Press CTRL-R to reload'\'' --header-lines=2 --preview='\''echo {}'\'' --preview-window=down,3,wrap | \
    awk '\''{print $2}'\'' | \
    xargs kill -9\
    '
alias ejetar 'udisksctl power-off -b'
alias gnome-control-center 'XDG_CURRENT_DESKTOP=Gnome /usr/bin/gnome-control-center'
alias ls eza
alias tmux-restore 'tmux new -d -t temp && tmux run-shell ~/.tmux/plugins/tmux-resurrect/scripts/restore.sh && tmux kill-session -t temp && tmux attach'
alias tty_fix 'sh ~/scripts/tty_fix.sh'

# Functions
function y
	set tmp (mktemp -t "yazi-cwd.XXXXXX")
	yazi $argv --cwd-file="$tmp"
	if read -z cwd < "$tmp"; and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
		builtin cd -- "$cwd"
	end
	rm -f -- "$tmp"
end

function fzfpass
    # Verificar se as dependências estão instaladas
    if not command -v fzf >/dev/null
        echo "Erro: fzf não está instalado"
        return 1
    end

    if not command -v fd >/dev/null
        echo "Erro: fd não está instalado"
        return 1
    end

    if not command -v keepassxc-cli >/dev/null
        echo "Erro: keepassxc-cli não está instalado"
        return 1
    end

    if not command -v wl-copy >/dev/null
        echo "Erro: wl-clipboard não está instalado"
        return 1
    end

    # Selecionar banco de dados
    set db_path (fd ".kdbx\$" $HOME | fzf --prompt="Selecione o banco de dados: ")

    if test -z "$db_path"
        echo "Nenhum banco selecionado"
        return 1
    end

    # Ler senha
    read -s -P "Digite a senha para KeePassXC: " keepasswd

    # Selecionar entrada e copiar senha
    printf "%s\n" "$keepasswd" | keepassxc-cli ls -q "$db_path" | fzf --multi --reverse --preview="echo {}" --preview-window=down,3,wrap | \
    while read -l entry
        printf "%s\n" "$keepasswd" | keepassxc-cli show -q "$db_path" "$entry" -a Password | tr -d '\n' | wl-copy
        echo "Senha copiada para clipboard: $entry"
    end
end


# Interactive shell initialisation
if status is-interactive
    set -U fish_greeting ""

    fzf --fish | FZF_CTRL_R_COMMAND= source

    [ "$TERM" = xterm-kitty ] && alias ssh="kitty +kitten ssh"
    
    set -x PATH $HOME/.config/herd-lite/bin $PATH 

    set -x COMPOSE_BAKE true
    set -x TERMINAL /usr/bin/kitty

    set -x EDITOR nvim

    set -Ux EZA_ICONS_AUTO 1

    thefuck --alias | source
    zoxide init fish --cmd cd | source
    atuin init fish --disable-up-arrow | source
    starship init fish | source
end
