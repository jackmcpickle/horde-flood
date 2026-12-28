#!/bin/sh
# commit-msg.sh FILE: the message in FILE must be a conventional commit.
PATH="$PATH:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin"
cog=$(mise which cog) || exit 1
# cocogitto 7.0.0 panics without a `user.name`, which git can do without (GIT_AUTHOR_NAME, or a
# guess from the account). Lend it a throwaway one; the commit's author is unaffected.
if [ -z "$(git config user.name)" ]; then
  home=$(mktemp -d) || exit 1
  trap 'rm -rf "$home"' EXIT
  printf '[user]\nname = commit-msg\nemail = commit-msg@invalid\n' > "$home/.gitconfig"
  HOME=$home XDG_CONFIG_HOME=$home "$cog" verify --file "$1"
else
  "$cog" verify --file "$1"
fi
