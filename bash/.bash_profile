#
# ~/.bash_profile
#

[[ -f ~/.bashrc ]] && . ~/.bashrc

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# bun
export BUN_INSTALL="$HOME/.bun"
if [[ -r "$HOME/.cargo/env" ]]; then
    . "$HOME/.cargo/env"
fi
