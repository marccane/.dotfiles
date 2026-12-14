#!/usr/bin/env bash
# One-script setup of the shell basics on a new machine.
#
#   curl -fsSL https://raw.githubusercontent.com/marccane/.dotfiles/master/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/marccane/.dotfiles/master/install.sh | bash -s -- --branch feina
#
# What it does:
#   1. installs the packages the basics need, if missing: zsh git curl fzf, alacritty
#      + the Hack font its config uses
#   2. clones this repo as a bare repo into ~/.dotfiles (the `dotfiles` alias) and
#      checks out ONLY the basics into ~ (sparse checkout): the shell files, the alias
#      files of the tier, plus the i3 / sway / polybar / nano configs when those
#      programs are present
#   3. installs oh-my-zsh and makes zsh the login shell
#   4. sets the commit identity of ~/.dotfiles (repo-local, so the dotfiles alias can commit)
#   5. installs the packages the tier's aliases use, from the tables at the top of
#      the alias files (apt and pacman only; AUR packages are listed, not installed)
#   6. downloads the files the tier's aliases use (the #@ lines at the top of the
#      alias files), when missing, e.g. the sound of whiteNoise
#
# Tiers (see the top of ~/.aliases): internal = zsh and terminal only, basic = +
# everyday software (git, okular, firefox, mpv, ...), full = everything.
#
# Files it would overwrite are moved to ~/.dotfiles-backup/<timestamp>/ first.
# Safe to re-run, also after an interrupted run (e.g. the network dropped).
# An existing full (non-sparse) ~/.dotfiles setup is left untouched.
#
# Options:
#   --branch NAME    branch to check out (default: master)
#   --tier NAME      internal, basic or full (default: the tier this machine had,
#                    else basic)
#   --no-packages    don't install packages (never runs sudo)
#   --no-chsh        don't change the login shell
#   --dry-run        only print what would be checked out / backed up / installed
set -euo pipefail

REPO_URL="${DOTFILES_REPO:-https://github.com/marccane/.dotfiles.git}"
PUSH_URL="git@github.com:marccane/.dotfiles.git"
GIT_NAME="Marc Cane"
GIT_EMAIL="marccane@users.noreply.github.com"
DOTDIR="$HOME/.dotfiles"
BRANCH=master
TIER=""
DO_PACKAGES=1
DO_CHSH=1
DRY_RUN=0

while [ $# -gt 0 ]; do
	case "$1" in
		--branch) BRANCH="$2"; shift 2 ;;
		--tier) TIER="$2"; shift 2 ;;
		--no-packages) DO_PACKAGES=0; shift ;;
		--no-chsh) DO_CHSH=0; shift ;;
		--dry-run) DRY_RUN=1; shift ;;
		-h|--help) echo "Usage: install.sh [--branch NAME] [--tier internal|basic|full] [--no-packages] [--no-chsh] [--dry-run]"; exit 0 ;;
		*) echo "Unknown option: $1" >&2; exit 1 ;;
	esac
done

case $TIER in
	""|internal|basic|full) ;;
	*) echo "--tier must be internal, basic or full" >&2; exit 1 ;;
esac
# No --tier: keep the tier this machine was set up with (git may not be installed yet).
[ -n "$TIER" ] || TIER="$(git --git-dir="$DOTDIR" config dotfiles.tier 2>/dev/null || true)"
[ -n "$TIER" ] || TIER=basic

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
has()  { command -v "$1" >/dev/null 2>&1; }
dot()  { git --git-dir="$DOTDIR" --work-tree="$HOME" "$@"; }

# --- 1. packages -------------------------------------------------------------
# Package names differ between distros. Only apt and pacman are tested.
if   has apt-get; then PM=apt
elif has pacman;  then PM=pacman
elif has dnf;     then PM=dnf
elif has zypper;  then PM=zypper
elif has brew;    then PM=brew
else PM=""
fi

packages() {
	case $1 in
		apt)    echo zsh git curl fzf alacritty fonts-hack ;;
		pacman) echo zsh git curl fzf alacritty ttf-hack ;;
		dnf)    echo zsh git curl fzf alacritty source-foundry-hack-fonts ;;
		zypper) echo zsh git curl fzf alacritty hack-fonts ;;
		brew)   echo zsh git curl fzf alacritty font-hack ;;
	esac
}

is_installed() {  # <package manager> <package>
	case $1 in
		apt)        dpkg-query -W -f='${Status}' "$2" 2>/dev/null | grep -q 'ok installed' ;;
		# -T also accepts a package that another one provides (e.g. ddcutil-git for ddcutil).
		pacman)     pacman -T "$2" >/dev/null 2>&1 ;;
		dnf|zypper) rpm -q "$2" >/dev/null 2>&1 ;;
		brew)       brew list "$2" >/dev/null 2>&1 ;;
	esac
}

APT_UPDATED=0
install_list() {  # <what> <package>...: installs the ones that are missing
	local what="$1" p missing=()
	shift
	for p in "$@"; do is_installed "$PM" "$p" || missing+=("$p"); done
	if [ ${#missing[@]} -eq 0 ]; then say "$what: all present"; return; fi
	if [ "$DO_PACKAGES" = 0 ] || [ "$DRY_RUN" = 1 ]; then
		warn "$what, missing (not installing): ${missing[*]}"; return
	fi
	say "Installing $what: ${missing[*]}"
	case $PM in
		apt)
			if [ "$APT_UPDATED" = 0 ]; then sudo apt-get update -qq; APT_UPDATED=1; fi
			sudo apt-get install -y "${missing[@]}" ;;
		pacman) sudo pacman -S --needed --noconfirm "${missing[@]}" ;;
		dnf)    sudo dnf install -y "${missing[@]}" ;;
		zypper) sudo zypper install -y "${missing[@]}" ;;
		brew)   brew install "${missing[@]}" ;;
	esac
}

install_packages() {
	if [ -z "$PM" ]; then
		warn "No known package manager; install zsh git curl fzf alacritty and the Hack font yourself"; return
	fi
	# shellcheck disable=SC2046  # one package per word
	install_list "Packages" $(packages "$PM")
}

# --- 2. dotfiles -------------------------------------------------------------
# Paths (gitignore-style, anchored at ~) to check out on this machine.
sparse_list() {
	cat <<-'EOF'
		/.zshrc
		/.aliases
		/.aliases.arch
		/.aliases.debian
		/.bashrc
		/.claude/CLAUDE.md
		/.claude/settings.json
		/.config/alacritty/
		/.config/fontconfig/conf.d/50-hack-fallback.conf
	EOF
	case $TIER in
		basic) echo /.aliases.basic ;;
		full)  echo /.aliases.basic; echo /.aliases.full ;;
	esac
	# Only useful (and error-free) where the syntax files exist (Arch package).
	[ -d /usr/share/nano-syntax-highlighting ] && echo /.nanorc
	if has i3;   then echo /.config/i3/;   echo /.config/wm-scripts/; echo /.xprofile; fi
	if has sway; then echo /.config/sway/; echo /.config/wm-scripts/; fi
	has polybar && echo /.config/polybar/
	return 0
}

setup_dotfiles() {
	# A repo with an index has been checked out before. If it isn't one of ours
	# (sparse), it's a hand-made full setup: don't touch it.
	if [ -e "$DOTDIR/index" ] && [ "$(dot config --bool core.sparseCheckout 2>/dev/null)" != true ]; then
		say "$DOTDIR already exists as a full checkout: leaving it untouched"
		return
	fi

	if [ ! -e "$DOTDIR" ]; then
		if [ "$DRY_RUN" = 1 ]; then
			# Clone somewhere disposable just to compute the file list.
			DOTDIR="$(mktemp -d)/dotfiles"
			trap 'rm -rf "$(dirname "$DOTDIR")"' EXIT
		fi
		say "Cloning $REPO_URL ($BRANCH) into $DOTDIR"
		# Clone next to the target and move it in only when complete, so a dropped
		# connection never leaves a half-cloned ~/.dotfiles behind.
		rm -rf "$DOTDIR.partial"
		git clone -q --bare --branch "$BRANCH" "$REPO_URL" "$DOTDIR.partial"
		mv "$DOTDIR.partial" "$DOTDIR"
	elif [ ! -e "$DOTDIR/index" ]; then
		say "Finishing an earlier, interrupted install in $DOTDIR"
	fi

	local list="$DOTDIR/info/sparse-checkout"
	if [ "$DRY_RUN" = 1 ]; then
		list="$(mktemp)"
	else
		# Idempotent, so an interrupted run is completed by just running again.
		dot config remote.origin.fetch "+refs/heads/*:refs/remotes/origin/*"
		dot config remote.origin.pushurl "$PUSH_URL"
		dot config status.showUntrackedFiles no
		dot config core.sparseCheckout true
		# Commit identity for this repo only: a work machine may use another one globally.
		dot config user.name "$GIT_NAME"
		dot config user.email "$GIT_EMAIL"
		# Remembered, so running this again without --tier keeps it.
		dot config dotfiles.tier "$TIER"
		dot fetch -q origin
		dot branch -q -u "origin/$BRANCH" "$BRANCH"
		mkdir -p "$DOTDIR/info"
	fi

	sparse_list | sort -u > "$list"
	say "Checking out:"; sed 's/^/      /' "$list"

	# Files from the repo that already exist in ~ with different content get backed up.
	local backup="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)" moved=0 f
	local -a paths=()
	while IFS= read -r f; do paths+=("$f"); done < <(sed 's|^/||; s|/$||' "$list")
	while IFS= read -r f; do
		[ -e "$HOME/$f" ] || [ -L "$HOME/$f" ] || continue
		if [ -f "$HOME/$f" ] && [ ! -L "$HOME/$f" ] &&
		   [ "$(git hash-object "$HOME/$f")" = "$(dot rev-parse "$BRANCH:$f")" ]; then
			continue
		fi
		moved=1
		if [ "$DRY_RUN" = 1 ]; then echo "      would back up ~/$f"; continue; fi
		mkdir -p "$backup/$(dirname "$f")"
		mv "$HOME/$f" "$backup/$f"
	done < <(dot ls-tree -r --name-only "$BRANCH" -- "${paths[@]}")
	[ "$moved" = 1 ] && [ "$DRY_RUN" = 0 ] && say "Backed up existing files to $backup"

	if [ "$DRY_RUN" = 1 ]; then return; fi
	# read-tree -mu honours info/sparse-checkout: only the listed paths land in ~.
	# Run it from ~: from inside another repo's work tree, git marks newly listed
	# paths as checked out without writing them.
	(cd "$HOME" && dot read-tree -mu "$BRANCH")
}

# --- 3. oh-my-zsh + login shell ----------------------------------------------
setup_zsh() {
	if [ "$DRY_RUN" = 1 ]; then return; fi
	if [ ! -d "$HOME/.oh-my-zsh" ]; then
		if has zsh && has curl; then
			say "Installing oh-my-zsh"
			local omz
			omz="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" ||
				{ warn "Could not download oh-my-zsh (network?). Run this script again."; exit 1; }
			# KEEP_ZSHRC: our .zshrc is already in place; don't let the installer replace it.
			RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$omz" "" --unattended
		else
			warn "zsh/curl missing: skipping oh-my-zsh"
		fi
	fi
	[ -f "$HOME/.aliases_private" ] || : > "$HOME/.aliases_private"

	local zsh_path; zsh_path="$(command -v zsh || true)"
	# The account's login shell, not $SHELL (that's whatever this session runs).
	local login_shell; login_shell="$(getent passwd "$(id -un)" 2>/dev/null | cut -d: -f7)"
	[ -n "$login_shell" ] || login_shell="${SHELL:-}"
	if [ "$DO_CHSH" = 1 ] && [ -n "$zsh_path" ] && [ "$(basename "$login_shell")" != zsh ]; then
		say "Changing login shell to $zsh_path (asks for your password)"
		# stdin may be the curl pipe; talk to the terminal directly.
		chsh -s "$zsh_path" < /dev/tty || warn "chsh failed; run: chsh -s $zsh_path"
	fi
}

# --- 5. packages the tier's aliases use ---------------------------------------
# Each alias file starts with a table: #| commands | arch | debian |
# The distro files' packages (pwntools, ...) count as full tier.
alias_files() {
	echo .aliases
	case $TIER in
		basic) echo .aliases.basic ;;
		full)
			echo .aliases.basic; echo .aliases.full
			if [ -f /etc/arch-release ]; then echo .aliases.arch; fi
			if [ -f /etc/debian_version ]; then echo .aliases.debian; fi
			;;
	esac
}

table_packages() {  # <column: 3 = arch, 4 = debian>; one package per line
	local f
	for f in $(alias_files); do dot show "$BRANCH:$f" 2>/dev/null || true; done |
		awk -F'|' -v c="$1" '/^#\|/ && $c !~ /^ *(-+|arch|debian) *$/ { print $c }' |
		tr -s ' ' '\n' | sed '/^$/d' | sort -u
}

install_tier_packages() {
	local col p pkgs=() aur=() rc=0
	case $PM in
		pacman) col=3 ;;
		apt)    col=4 ;;
		*) warn "Packages for the $TIER tier: only apt and pacman are supported. They are listed at the top of each ~/.aliases* file."; return ;;
	esac
	while IFS= read -r p; do
		case $p in
			aur:*) aur+=("${p#aur:}") ;;
			*)     pkgs+=("$p") ;;
		esac
	done < <(table_packages "$col")
	install_list "Packages for the $TIER tier" ${pkgs[@]+"${pkgs[@]}"} || rc=$?
	if [ ${#aur[@]} -gt 0 ]; then warn "From the AUR, install these yourself: ${aur[*]}"; fi
	return $rc
}

# --- 6. files the tier's aliases use ------------------------------------------
# Each alias file lists them at its top: #@ <path under ~> <sha1> <url>
sha1_of() {
	if has sha1sum; then sha1sum "$1" | cut -d' ' -f1
	else shasum -a 1 "$1" | cut -d' ' -f1
	fi
}

download_tier_files() {
	local f path sum url dest rc=0
	while read -r path sum url; do
		dest="$HOME/$path"
		[ -e "$dest" ] && continue
		if [ "$DRY_RUN" = 1 ]; then say "Would download ~/$path from $url"; continue; fi
		say "Downloading ~/$path"
		mkdir -p "$(dirname "$dest")"
		# Into a .partial file first, so a dropped connection leaves nothing half done.
		if ! curl -fL --retry 3 --progress-bar -o "$dest.partial" "$url"; then
			warn "Could not download $url"; rm -f "$dest.partial"; rc=1; continue
		fi
		if [ "$(sha1_of "$dest.partial")" != "$sum" ]; then
			warn "~/$path: the download from $url has an unexpected checksum; left as $dest.partial"
			rc=1; continue
		fi
		mv "$dest.partial" "$dest"
	done < <(for f in $(alias_files); do dot show "$BRANCH:$f" 2>/dev/null || true; done |
		sed -n 's/^#@ *//p')
	return $rc
}

install_packages
setup_dotfiles
setup_zsh
# Last, and not fatal: these can be many packages and files, and the basics are in place already.
install_tier_packages || warn "Installing the $TIER tier's packages failed; run this script again to retry"
download_tier_files || warn "Some downloads failed; run this script again to retry"

if [ "$DRY_RUN" = 1 ]; then say "Dry run: nothing changed"; exit 0; fi
say "Done. Open a new terminal (or run: exec zsh)."
say "Aliases tier: $TIER. Change it by running this script again with --tier internal|basic|full"
say "Manage the files with: dotfiles status / dotfiles pull / dotfiles push"
say "Add more files to this machine: edit $DOTDIR/info/sparse-checkout, then: dotfiles read-tree -mu HEAD"
if has i3 || has sway; then say "Reload your window manager config (\$mod+Shift+c) to pick up its config."; fi
