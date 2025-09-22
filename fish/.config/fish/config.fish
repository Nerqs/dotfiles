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

function ftrash-restore
    trash-list | awk '{print $3}' | fzf -m --tac | xargs -I {} sh -c 'echo "0" | trash-restore "$1"' _ {}
end

function ftrash-delete
    trash-list | awk '{print $3}' | fzf -m --tac | xargs -roI {} trash-rm {}
end

function fzfpass
    # Configuração do tempo para limpar clipboard (em segundos)
    set clipboard_timeout 10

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

    # Buscar bancos de dados disponíveis
    set db_files (fd ".kdbx\$" $HOME)
    
    if test (count $db_files) -eq 0
        echo "Nenhum banco de dados .kdbx encontrado"
        return 1
    else if test (count $db_files) -eq 1
        # Se há apenas um banco, usar automaticamente
        set db_path $db_files[1]
        echo "Usando banco de dados: $db_path"
    else
        # Se há múltiplos bancos, permitir seleção
        set db_path (printf "%s\n" $db_files | fzf --prompt="Selecione o banco de dados: ")
        
        if test -z "$db_path"
            echo "Nenhum banco selecionado"
            return 1
        end
    end

    # Ler senha
    read -s -P "Digite a senha para KeePassXC: " keepasswd

    # Listar entradas e permitir seleção
    set entries (printf "%s\n" "$keepasswd" | keepassxc-cli ls -q "$db_path")
    
    if test $status -ne 0
        echo "Erro ao acessar o banco de dados"
        return 1
    end

    set selected_entry (printf "%s\n" $entries | fzf --multi --reverse --preview="echo {}" --preview-window=down,3,wrap)
    
    # Verificar se uma entrada foi selecionada (se o usuário não cancelou)
    if test -z "$selected_entry"
        echo "Nenhuma entrada selecionada"
        return 1
    end

    # Copiar senha da entrada selecionada
    set -l password (printf "%s\n" "$keepasswd" | keepassxc-cli show -q "$db_path" "$selected_entry" -a Password | tr -d '\n')

    # Verificar se a senha foi obtida com sucesso
    if test $status -ne 0 -o -z "$password"
        echo "Erro ao obter a senha"
        return 1
    end

    # Copiar para clipboard
    echo -n "$password" | wl-copy
    
    if test $status -eq 0
        echo "Senha copiada para clipboard: $selected_entry"
        echo "Clipboard será limpo em $clipboard_timeout segundos..."

        # Limpar clipboard após o timeout (em background)
        nohup sh -c "
            sleep $clipboard_timeout
            echo '' | wl-copy
            if command -v cliphist >/dev/null; then
                cliphist delete-query '$password'
            fi
            set -e password
        " >/dev/null 2>&1 &
        disown
    else
        echo "Erro ao copiar senha"
        return 1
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
