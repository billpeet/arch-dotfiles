#
# ~/.bashrc
#

# User-installed tools in login shells and terminals launched directly by KDE.
export PNPM_HOME="${PNPM_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/pnpm}"
for tool_bin in "$PNPM_HOME/bin" "${CARGO_HOME:-$HOME/.cargo}/bin" \
                "${GOBIN:-${GOPATH:-$HOME/go}/bin}" "$HOME/.dotnet/tools" \
                "$HOME/.bun/bin" "$HOME/.npm-global/bin" /usr/lib/rustup/bin; do
    case ":$PATH:" in
        *":$tool_bin:"*) ;;
        *) PATH="$PATH:$tool_bin" ;;
    esac
done
unset tool_bin
export PATH

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '
export PATH="$HOME/.local/bin:$PATH"
if [[ -r "$HOME/.cargo/env" ]]; then
    . "$HOME/.cargo/env"
fi

# Keep the custom prompt and key bindings local to interactive Ghostty sessions.
if [[ ${TERM_PROGRAM:-} == ghostty && ${TERM:-} != dumb && -r ~/.config/ghostty/interactive.bash ]]; then
    source ~/.config/ghostty/interactive.bash
fi
