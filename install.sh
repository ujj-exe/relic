#!/bin/sh
# Install relic: memory for AI agents.
#   curl -fsSL https://github.com/ujj-exe/relic/releases/latest/download/install.sh | sh
# Env:
#   RELIC_VERSION       tag to install (default: latest release)
#   RELIC_INSTALL_DIR   where to put the binary (default: ~/.local/bin)
#   RELIC_REPO_SLUG     GitHub owner/repo (default: ujj-exe/relic)
set -eu

slug="${RELIC_REPO_SLUG:-ujj-exe/relic}"
version="${RELIC_VERSION:-latest}"
dir="${RELIC_INSTALL_DIR:-$HOME/.local/bin}"

say() { printf '%s\n' "$*"; }
die() { printf 'relic install: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "needs $1"; }
need curl
need tar
need uname

case "$(uname -s)" in
  Darwin) os=apple-darwin ;;
  Linux) os=unknown-linux-gnu ;;
  *) die "unsupported OS $(uname -s) (macOS and Linux only for now)" ;;
esac
case "$(uname -m)" in
  arm64 | aarch64) arch=aarch64 ;;
  x86_64 | amd64) arch=x86_64 ;;
  *) die "unsupported CPU $(uname -m)" ;;
esac
target="$arch-$os"
asset="relic-$target.tar.gz"

auth=""
[ -n "${GITHUB_TOKEN:-}" ] && auth="Authorization: Bearer $GITHUB_TOKEN"
api() { if [ -n "$auth" ]; then curl -fsSL -H "$auth" -H "Accept: application/vnd.github+json" "$@"; else curl -fsSL -H "Accept: application/vnd.github+json" "$@"; fi; }

if [ "$version" = latest ]; then rel="https://api.github.com/repos/$slug/releases/latest"
else rel="https://api.github.com/repos/$slug/releases/tags/$version"; fi
meta="$(api "$rel")" || die "cannot read release $version of $slug (private repo? set GITHUB_TOKEN)"

# asset API URLs work for public and private repositories alike
url_of() { printf '%s' "$meta" | tr -d '\n\r' | tr ',' '\n' | grep -B3 "\"name\": *\"$1\"" | sed -n 's/.*"url": *"\(https:[^"]*\/assets\/[0-9]*\)".*/\1/p' | head -n1; }
bin_url="$(url_of "$asset")"
sum_url="$(url_of "$asset.sha256")"
[ -n "$bin_url" ] || die "no build for $target in release $version"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fetch() { if [ -n "$auth" ]; then curl -fsSL -H "$auth" -H "Accept: application/octet-stream" -o "$2" "$1"; else curl -fsSL -H "Accept: application/octet-stream" -o "$2" "$1"; fi; }
say "downloading $asset ($version)"
fetch "$bin_url" "$tmp/$asset"
if [ -n "$sum_url" ]; then
  fetch "$sum_url" "$tmp/$asset.sha256"
  want="$(cut -d' ' -f1 < "$tmp/$asset.sha256")"
  if command -v sha256sum >/dev/null 2>&1; then got="$(sha256sum "$tmp/$asset" | cut -d' ' -f1)"
  else got="$(shasum -a 256 "$tmp/$asset" | cut -d' ' -f1)"; fi
  [ "$want" = "$got" ] || die "checksum mismatch for $asset"
  say "checksum ok"
fi
tar -C "$tmp" -xzf "$tmp/$asset"
mkdir -p "$dir"
install -m 755 "$tmp/relic-$target/relic" "$dir/relic" 2>/dev/null || { cp "$tmp/relic-$target/relic" "$dir/relic" && chmod 755 "$dir/relic"; }
say "installed $dir/relic"
# The embedding model (639 MB) ships with relic; it is used by default on Apple Silicon and off elsewhere.
if [ -z "${RELIC_NO_MODEL:-}" ]; then "$dir/relic" embed --setup || say "model download failed; retry later with: relic embed --setup"; fi
case ":$PATH:" in *":$dir:"*) ;; *) say "note: $dir is not on your PATH; add it, e.g.  export PATH=\"$dir:\$PATH\"" ;; esac
# Offer to connect the agents found on this machine (asks once; never without a terminal unless RELIC_SETUP=yes).
agents=""
command -v claude >/dev/null 2>&1 && agents="$agents claude"
command -v codex >/dev/null 2>&1 && agents="$agents codex"
{ command -v cursor >/dev/null 2>&1 || [ -d "$HOME/.cursor" ]; } && agents="$agents cursor"
{ command -v opencode >/dev/null 2>&1 || [ -d "$HOME/.config/opencode" ]; } && agents="$agents opencode"
answer="${RELIC_SETUP:-}"
if [ -n "$agents" ] && [ -z "$answer" ] && [ -r /dev/tty ] && [ -w /dev/tty ]; then
  printf 'Connect relic to%s? It registers relic in each, and records sessions where supported. [Y/n] ' "$agents" > /dev/tty
  read -r answer < /dev/tty || answer=n
  [ -z "$answer" ] && answer=yes
fi
case "$answer" in
  y | Y | yes | YES)
    for a in $agents; do
      if [ "$a" = opencode ]; then "$dir/relic" setup "$a" || say "setup $a failed"
      else "$dir/relic" setup "$a" --hooks || say "setup $a failed"; fi
    done
    exit 0 ;;
esac

say ""
say "Connect it to your agent:"
say "  relic setup claude   # Claude Code"
say "  relic setup codex    # Codex CLI"
say "  relic setup cursor   # Cursor"
say "  relic setup opencode # OpenCode"
say "  relic setup print    # JSON for any other MCP client"