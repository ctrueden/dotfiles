# Wrappers for the v (view) and e (edit) scripts in bin/files, which
# turn shell function names into the file:line where they are defined,
# since the scripts themselves cannot see the shell's functions.

_view_fn() {
	: << 'DOC'
Print the file:line defining the given shell function, if any.
DOC
	test ! -e "$1" || return 1
	case "$(shell_name)" in
		zsh)
			local file=${functions_source[$1]}
			test -f "$file" || return 1
			local line=$(grep -nE "^[[:space:]]*(function[[:space:]]+)?$1[[:space:]]*(\(\)|\{|$)" "$file" | head -n1 | cut -d: -f1)
			echo "$file:${line:-1}"
			;;
		bash)
			local restore=$(shopt -p extdebug) def
			shopt -s extdebug
			def=$(declare -F "$1")
			$restore
			test "$def" || return 1
			def=${def#"$1 "}
			echo "${def#* }:${def%% *}"
			;;
		*) return 1 ;;
	esac
}

_view_run() {
	local cmd=$1 n
	shift
	n=$#
	while [ "$n" -gt 0 ]; do
		set -- "$@" "$(_view_fn "$1" || printf '%s' "$1")"
		shift
		n=$((n - 1))
	done
	command "$cmd" "$@"
}

v() { _view_run v "$@"; }
e() { _view_run e "$@"; }
