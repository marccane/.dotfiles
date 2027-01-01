# Global Claude Code Instructions

## Linux Commands

Never execute commands with `sudo`. If a command requires elevated privileges, tell the user the exact command to run and let them execute it themselves.

## Firewall (nftables, ArchTorre)

This machine drops incoming connections by default. `/etc/nftables.conf` (table `inet filter`, input `policy drop`) allows only ssh, mDNS (UDP 5353), loopback, ICMP and established/related traffic. Anything else from another host is rejected as admin-prohibited or times out. Localhost always works, so a server that answers `curl localhost` and fails from the phone/LAN/another box is the firewall, not the app. Outbound is unrestricted; forward is `policy drop` (matters for VMs/containers/IP forwarding).

- Whenever a task needs an inbound connection from another host (dev server tested from another device, LAN service, reverse shell/callback, UDP discovery…), give the user the rule to open that port up front, before any debugging. `nft` needs root, so per the sudo rule the user runs it:
  - Temporary: `sudo nft insert rule inet filter input tcp dport <PORT> accept comment "<why>"` (`udp dport` for UDP). Use `insert`, not `add`: `add` appends after the reject rule and has no effect.
  - Remove when done: `sudo nft -a list chain inet filter input` to see handles, then `sudo nft delete rule inet filter input handle <N>`.
  - Permanent: add `tcp dport <PORT> accept comment "<why>"` next to the ssh line in `/etc/nftables.conf`, then `sudo systemctl restart nftables`. That restart (and a reboot) drops every temporary rule.
- The server must also bind to `0.0.0.0`/the LAN address, not just `127.0.0.1`.
- `systemctl status nftables` shows `inactive (dead)`. That is normal: it's a oneshot that loads the ruleset at boot. `nft list ruleset` fails without root; `lsmod | grep nft_` shows the rules are loaded.

## Git

Commit finished work automatically, on the default branch, without asking first and without opening a feature branch. Match the repository's existing commit message style.

Do not push. Pushing stays an explicit request, so there is a review point before anything reaches a remote. Individual projects may override this and ask for pushing to be automatic too; that belongs in the project's own instructions.

This applies to work that is complete and verified. Nothing half-finished gets committed, and what was committed is always reported.

## Session notes

Put small standalone markdown write-ups from a session in `~/txts/ai_mds/`. These are notes worth keeping, such as how something was fixed, how a setup works, or a recipe. Not the scratchpad, and not a file inside an unrelated repo.
- Match the existing notes there: English, a `# Title`, short sections, commands in code blocks, a descriptive snake_case filename.
- This is for short context/session notes only. Documentation that belongs to a project goes in that project.
- `~/txts` is not a git repo on this machine, so there is nothing to commit.

## Markdown

The user reads Markdown in Okular, which renders it with the discount library. Discount is stricter than GitHub, so in every Markdown file you write:

- Leave a blank line before a list, unless it comes right after a heading. A list straight after a paragraph or a bold label line (`**Problems**`) is joined into that paragraph as plain text, with no line breaks between the points.
- Leave two blank lines after a closing code fence before the next block. With only one, discount pulls the following list or table into the code block's paragraph.
- Separate lines that are separate statements (e.g. `**Source:** …` then `**Status:** …`) with a blank line: consecutive lines join into one paragraph.
- Sub-items indented by two spaces render as nested lists.

To check a file close to how Okular shows it, render it with discount's CLI: `markdown -f fencedcode,githubtags,autolink FILE.md`. A list that didn't render shows up as `- ` lines inside a `<p>`.

## Shell aliases and zsh quirks

The Bash tool runs **zsh** with the user's aliases and functions loaded: about 400 aliases from the `~/.aliases*` files (split by tier, see the top of `~/.aliases`) and the oh-my-zsh git plugin. Bypass any alias with `command X` or `\X`. Audited on this machine 2026-11-02.

**Commands that hang.** They prompt for a y/n answer. With no TTY they block until the timeout.
- `mv='mv -i'` and `cp='cp -i'` prompt before overwriting. Use `command mv -f` / `command cp -f`.
- `rm='rm -I'` prompts when removing more than 3 files or removing recursively. Use `command rm`.

**Changed behaviour**
- `file='file -L'` follows symlinks.
- `objdump='objdump -M intel'`: for ARM use `arm-none-eabi-objdump` or `command objdump`.
- `dd='dd status=progress'` prints progress to stderr. `shred='shred -n1 --remove=wipe'` also deletes the file.
- A `git` function makes `git clone` always add `--recursive`. `history=omz_history`.
- Short names that are commands:
  - `_='sudo '` — never use.
  - `please=sudo`, `c=cat`, `g=git`, `py=python`, `sl=ls`, `rd=rmdir`, `code=codium`.
  - `1`..`9` run `cd -N`, and `-` runs `cd -`.
  - `autocd` is on: a bare directory name typed as a command cds into it.

**Aliases that push or destroy.** Never run these without an explicit request.
- Push: `gp`, `ggpush`, `gpf`, `gpf!`, `gpsup`, `gpoat`, `dfp`.
- Destructive: `gpristine`, `gwipe`, `grhh`, `groh`, `gbgD`, `gclean`, `gwip`/`gunwip`.

**Git repo that `git rev-parse` can't see.** A bare repo with work tree `$HOME`. Check it before saying a file "isn't in git". Run `ls-files` from `$HOME`, because it only lists files under cwd.
- `dotfiles` = `/usr/bin/git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME` (branch `master` on this machine).
  - It tracks the `~/.aliases*` files, `~/.zshrc`, and this file.
  - The user often has their own uncommitted hunks there; commit only your own.

**zsh quirks**
- `NOMATCH` is on, so an unmatched glob is an error ("no matches found"). `nobareglobqual` is set, so `*(N)` doesn't work. Use `setopt nullglob` or quote the pattern.
- Globs don't expand in scalar assignments: `R=dir/*.a` stays literal. Unquoted `$var` isn't word-split; use `${=var}`.
- Python resolves to pyenv shims; `~/.python-version` = system.
- Claude Code itself (not the user's aliases) wraps `grep` as ugrep with `--ignore-files -I`. In recursive searches this skips `.gitignore`d files and binary files. Use `command grep` for `.a`/`.bin` files or ignored dirs. It also wraps `find` (bfs) and `pkill`.
