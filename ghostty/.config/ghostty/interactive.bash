# Up and Down search the current prefix, or all history on an empty line.
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'
bind '"\eOA": history-search-backward'
bind '"\eOB": history-search-forward'

# Use Git's bundled completion when bash-completion isn't already handling it.
if ! declare -F _comp_load >/dev/null && ! complete -p git &>/dev/null &&
   [[ -r /usr/share/git/completion/git-completion.bash ]]; then
    source /usr/share/git/completion/git-completion.bash
fi

if [[ -x /usr/bin/starship && -r ~/.config/ghostty/starship.toml ]]; then
    export STARSHIP_CONFIG="$HOME/.config/ghostty/starship.toml"
    eval "$(/usr/bin/starship init bash --print-full-init)"
fi
