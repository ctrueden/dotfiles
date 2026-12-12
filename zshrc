test "$DEBUG" && echo "[zshrc] Initializing..."

# HACK: Make IntelliJ shut up about shell initialization.
# https://youtrack.jetbrains.com/articles/SUPPORT-A-1727/Shell-Environment-Loading
test -z "$INTELLIJ_ENVIRONMENT_READER" || return

# --== terminal multiplexer ==--

test "$DEBUG" && echo "[zshrc] Configuring terminal multiplexer..."

# Note: ~/.zshenv did this already, but on macOS, /etc/zprofile has since
# reordered the PATH for login shells. And the multiplexer below starts
# its server with this PATH, for the commands that server runs itself.
source "$DOTFILES"/lib/path.sh

# Note: This is sourced before lib/multiplexer.sh so that the tmux
# client sends EDITOR and VISUAL on attach (see update-environment in
# tmux/tmux.conf), for programs opening an editor in a new window.
source "$DOTFILES"/lib/editor.sh

source "$DOTFILES"/lib/multiplexer.sh

# --== progress bar ==--

test "$DEBUG" && echo "[zshrc] Initializing progress bar..."

source "$DOTFILES"/lib/progress.sh
_plugins=("$DOTFILES"/plugins/*.sh "$DOTFILES"/plugins/*.zsh)
_progress_init $((${#_plugins} + 4))  # Note: 4 for the zpm, oh-my-zsh, libs, and plugins steps.
_progress "zpm"

# --== zpm ==--

ZPM_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins/@zpm"
if [[ ! -f "$ZPM_DIR/zpm.zsh" ]]; then
	test "$DEBUG" && echo "[zshrc] Installing zpm..."
	GIT=$(command -v git)
	test -x "$GIT" || GIT=/usr/bin/git
	test -x $GIT || GIT=/usr/local/bin/git
	test -x $GIT || GIT=/ucrt64/bin/git
	test -x $GIT || GIT=/clangarm64/bin/git
	test -x $GIT || {
		echo "[ERROR] No git executable found. Cannot install zpm."
		exit 1
	}
	# Note: Clone beside it, then move it into place, so that a shell starting
	# meanwhile (e.g. another tab) never sees a partial clone. If another shell
	# finishes first, its clone is used and this one is discarded.
	_zpm_tmp="$ZPM_DIR.tmp.$$"
	$GIT clone --recursive https://github.com/zpm-zsh/zpm "$_zpm_tmp" &&
		{ [[ -e "$ZPM_DIR" ]] || mv -- "$_zpm_tmp" "$ZPM_DIR"; }
	rm -rf -- "$_zpm_tmp"
	unset _zpm_tmp
	[[ -f "$ZPM_DIR/zpm.zsh" ]] ||
		echo "[ERROR] zpm is not installed. Remove $ZPM_DIR and open a new shell."
fi

source "$ZPM_DIR/zpm.zsh"
_progress oh-my-zsh

# --== oh-my-zsh ==--

# Note: oh-my-zsh.sh normally sets this, but zpm loads omz pieces without it,
# and zpm itself stopped setting it in v6. Plugins (e.g. last-working-dir)
# then write their caches to the filesystem root.
ZSH_CACHE_DIR="${ZSH_CACHE_HOME:-${XDG_CACHE_HOME:-$HOME/.cache}/zsh}"
mkdir -p "$ZSH_CACHE_DIR"

# Disable oh-my-zsh's automatic updates; we'll use "zgen update" instead.
export DISABLE_AUTO_UPDATE="true"

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to disable auto-setting terminal title.
DISABLE_AUTO_TITLE="true"

# Uncomment the following line to display red dots whilst waiting for completion.
COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
DISABLE_UNTRACKED_FILES_DIRTY="true"

# Set the command execution time stamp shown in the history command output.
# The optional three formats: "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
HIST_STAMPS="yyyy-mm-dd"

_progress "oh-my-zsh libs"
zpm load @omz
omz_libs=(
	@omz/lib/async_prompt          # dependency of lib/git
	@omz/lib/compfix               # detect completions insecurities
	@omz/lib/completion            # foundational tab completion logic
	@omz/lib/directories           # succinct aliases to work with directories
	@omz/lib/functions             # oh-my-zsh utility functions
	@omz/lib/git                   # git-related utility functions
	@omz/lib/grep                  # grep utility functions and aliases
	@omz/lib/history               # command history configuration
	@omz/lib/key-bindings          # key bindings for emacs/vi behavior
	@omz/lib/misc                  # miscellaneous
	@omz/lib/spectrum              # make using 256 colors in zsh less painful
	@omz/lib/theme-and-appearance  # theme support
)
zpm load $omz_libs

# --== plugins ==--

_progress "zpm plugins"
zsh_plugins=(
	@omz/vi-mode                          # vi mode CLI instead of emacs
	@omz/brew                             # homebrew completion
	@omz/cp                               # cpv shows progress while file is copying
	@omz/encode64                         # e64 and d64 for base64 encoding and decoding
	@omz/extract                          # extract command for unpacking many archives
#	@omz/gh                               # gh (github CLI) completion logic
	@omz/git                              # git aliases and improved completion
	@omz/history                          # history aliases
	@omz/jsontools                        # json functions
	@omz/last-working-dir                 # return to last dir in new shell instances
	@omz/mvn                              # maven color, aliases and completion
	@omz/npm                              # npm completion
	@omz/urltools                         # urlencode and urldecode functions
	@omz/vundle                           # plugin manager for vim
	@omz/web-search                       # web search commands (google etc.)
	@omz/z                                # z "jump around" command
	esc/conda-zsh-completion              # tab completion for conda
	gradle/gradle-completion              # gradle completion
	lukechilds/zsh-nvm                    # node version manager (nvm)
	micrenda/zsh-nohup                    # add nohup to command by pressing ctrl+H
	zpm-zsh/check-deps                    # check for needed but missing dependencies
	zpm-zsh/clipboard                     # add pbcopy, pbpaste, and clip functions
	zpm-zsh/colorize                      # use grc to colorize various command output
	zpm-zsh/command-not-found             # suggest packages if a command is not found
	zpm-zsh/fast-syntax-highlighting      # syntax highlighting at the prompt
	zpm-zsh/history-search-multi-word     # make ^R search multiple ANDed keywords
	zpm-zsh/zsh-autosuggestions           # suggest completions based on previous ones
	zpm-zsh/zsh-history-substring-search  # history search (e.g. up arrow)
	zsh-users/zsh-completions             # unstable tab completion plugins
)
test "$(uname)" != Darwin || zsh_plugins=($zsh_plugins @omz/macos)
zpm load $zsh_plugins 2> >(grep -v '^cp: \(cannot copy cyclic symbolic link\|.*directory causes a cycle\)' >&2)
#                     ^ HACK: Suppress annoying warnings from cp.

# Note: omz/lib/completion leaves cache-path empty here, which means
# ~/.zcompcache, so set it after the plugins have loaded.
zstyle ':completion:*' cache-path "$ZSH_CACHE_DIR/zcompcache"

# use ctrl+] for zsh-nohup plugin
bindkey "\C]" nohup-command-line

for plugin in $_plugins
do
	_progress "plugin '${plugin:t}'"
	source "$plugin"
done
_progress_done
unset _plugins

if has starship; then
	eval "$(starship init zsh)"
else
	source "$DOTFILES"/themes/curtis.zsh-theme
fi

test "$DEBUG" && echo "[zshrc] Done!"
