# Loads lib/env.conf into the environment of a shell. Sourced by ~/.zshenv (so
# every zsh gets it), ~/.bash_profile and bashrc; the same file reaches
# non-shell programs through systemd, per setup.sh.
#
# Note: Sourcing it again is harmless. Keep it fast: zsh runs this for every
# shell, scripts included.

# Note: On Windows, MSYS rewrites exported paths into Windows form (C:/...)
# for native programs, so a shell started by one (PowerShell, Claude Code, ...)
# inherits them that way, and zsh takes them for relative paths. So convert
# them back. This spawns cygpath only when such a path is present.
for _env_var in XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME \
  ZSH_DATA_HOME ZSH_CACHE_HOME
do
  eval "_env_val=\${$_env_var-}"
  case "$_env_val" in
    [A-Za-z]:[\\/]*) eval "$_env_var=\$(cygpath -u \"\$_env_val\")" ;;
  esac
done
unset _env_var _env_val

set -a
. "${DOTFILES:?}"/lib/env.conf
# Note: See env-unix.conf for why Windows skips it.
case "${OSTYPE-}" in
  msys*|cygwin*) ;;
  *) . "$DOTFILES"/lib/env-unix.conf ;;
esac
set +a
