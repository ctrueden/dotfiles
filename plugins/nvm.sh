# Warn when the shell's stub rc file sets NVM_DIR, as nvm's installer does.
# Note: The stub runs after lib/env-unix.conf, so its NVM_DIR wins, and
# zsh-nvm then clones a fresh, empty nvm there.
if [ -z "$IS_WINDOWS" ]; then
  _nvm_rc="$HOME/.$(shell_name)rc"
  if grep -qs 'NVM_DIR=' "$_nvm_rc"; then
    >&2 echo "[WARNING] $_nvm_rc sets NVM_DIR, overriding lib/env-unix.conf; remove nvm's lines from it."
  fi
  unset _nvm_rc
fi
