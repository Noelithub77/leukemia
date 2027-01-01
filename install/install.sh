#!/bin/sh
# shellcheck disable=SC2034,SC2154,SC2100
# Installs leukemia: beil, an 8051 IDE, and broteus, a circuit simulator.
#   curl -fsSL https://leukemia.allpyq.in/install.sh | sh
# Without questions: add `-s -- --yes`, or name what you want, as in `-s -- beil`.
# To remove it: `-s -- --remove`. Labs are always kept.
# The programs run `--update VERSION` by themselves; see pkg/studio/update.blood.
set -eu

# The braces make the shell read all of it first, so a download cut short runs nothing.
{

releases=https://github.com/Noelithub77/leukemia/releases
site=$releases/latest/download
data="${XDG_DATA_HOME:-$HOME/.local/share}"
home="$data/leukemia"
bin="$HOME/.local/bin"
apps="$HOME/Applications"
system=$(uname -s)

if [ -t 1 ]; then
    red=$(printf '\033[38;2;224;48;76m') gold=$(printf '\033[38;2;201;161;100m') dim=$(printf '\033[2m') bold=$(printf '\033[1m') off=$(printf '\033[0m')
else red='' gold='' dim='' bold='' off=''; fi
say() { printf '  %s\n' "$*"; }
done_() { printf '  %s●%s %s\n' "$gold" "$off" "$*"; }
die() { printf '\n  %s%s%s\n\n' "$red" "$*" "$off" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }

remove() {
    for n in beil broteus; do
        rm -f "$home/bin/$n" "$data/applications/$n.desktop" "$data/icons/hicolor/scalable/apps/$n.svg"
        [ -L "$bin/$n" ] && rm -f "$bin/$n"
        if [ "$system" = Darwin ]; then rm -rf "$apps/$n.app"; fi
    done
    rm -rf "${home:?}/bin" "$home/templates" "$home/licenses" "$home/LICENSE"
    done_ "Removed. Your labs are still in $home/labs"
}

case "$system-$(uname -m)" in
    Linux-x86_64) archive=leukemia-linux-x86_64.tar.gz ;;
    Darwin-arm64) archive=leukemia-macos-arm64.tar.gz ;;
    Darwin-*) die "Ready-made programs are for Apple silicon. On an Intel Mac, build from source." ;;
    *) die "There is no ready-made program for $system $(uname -m) yet. You can build from source." ;;
esac

# What to offer. The programs are always listed, helpers only when missing.
beil=1 broteus=1 sdcc='' ffmpeg='' fonts=''
if ! has sdcc && [ ! -x /opt/homebrew/bin/sdcc ]; then sdcc=1; fi
if ! has ffmpeg && [ ! -x /opt/homebrew/bin/ffmpeg ]; then ffmpeg=1; fi
if [ "$system" = Linux ] && has fc-list && ! fc-list | grep -q 'Liberation'; then fonts=1; fi

ask=1 running=''
if [ "${1:-}" = --update ]; then running=${2:?}; set -- --yes; fi
for a in "$@"; do
    case "$a" in
        --yes|-y) ask= ;;
        --remove) remove; exit 0 ;;
        beil) ask=; broteus=0 ;;
        broteus) ask=; beil=0 ;;
        *) die "Unknown option $a" ;;
    esac
done
if [ $# -gt 1 ] && [ "$beil$broteus" = 00 ]; then beil=1 broteus=1; fi
# Without a terminal there is nobody to ask.
terminal=/dev/tty
if ! (: </dev/tty >/dev/tty) 2>/dev/null; then ask='' terminal=/dev/null; fi

items='beil broteus'
for i in sdcc ffmpeg fonts; do eval "[ -n \"\$$i\" ]" && items="$items $i"; done
count=$(echo "$items" | wc -w | tr -d ' ')

about() {
    case $1 in
        beil) echo '8051 IDE and debugger' ;;
        broteus) echo 'circuit simulator' ;;
        sdcc) echo 'compiler, needed to build labs' ;;
        ffmpeg) echo 'for recording video' ;;
        fonts) echo 'Liberation, for sharp text' ;;
    esac
}

draw() {
    n=0
    for i in $items; do
        eval "on=\$$i"
        if [ $n = "$at" ]; then point="${red}›$off"; else point=' '; fi
        if [ "$on" = 1 ]; then mark="${red}■$off"; else mark="${dim}□$off"; fi
        printf '\r\033[K  %s %s  %s%-9s%s %s%s%s\n' "$point" "$mark" "$bold" "$i" "$off" "$dim" "$(about "$i")" "$off"
        n=$((n + 1))
    done >/dev/tty
}

choose() {
    at=0
    kept=$(stty -g </dev/tty)
    trap 'stty "$kept" </dev/tty; printf "\033[?25h" >/dev/tty' EXIT
    trap 'exit 130' INT TERM
    printf '\033[?25l  %sSpace to tick, Enter to install, q to quit%s\n\n' "$dim" "$off" >/dev/tty
    stty -echo -icanon min 1 time 0 </dev/tty
    draw
    while :; do
        key=$(dd bs=1 count=1 2>/dev/null </dev/tty | od -An -tx1 | tr -d ' \n')
        if [ "$key" = 1b ]; then
            # An arrow is Escape and two more bytes; Escape alone sends nothing else.
            stty min 0 time 1 </dev/tty
            key=$(dd bs=1 count=2 2>/dev/null </dev/tty | od -An -tx1 | tr -d ' \n')
            stty min 1 time 0 </dev/tty
            case $key in 5b41|4f41) key=up ;; 5b42|4f42) key=down ;; '') key=quit ;; esac
        fi
        case $key in
            up|6b) at=$(((at + count - 1) % count)) ;;
            down|6a|09) at=$(((at + 1) % count)) ;;
            20)
                i=$(echo "$items" | cut -d' ' -f$((at + 1)))
                eval "on=\$$i"
                eval "$i=$((1 - on))" ;;
            0a|0d|'') break ;;
            quit|71) printf '\n' >/dev/tty; exit 130 ;;
        esac
        printf '\033[%dA' "$count" >/dev/tty
        draw
    done
    stty "$kept" </dev/tty
    printf '\033[?25h\n' >/dev/tty
    trap - EXIT INT TERM
}

# An update brings only the programs that are here, and tells them how it goes in one line.
if [ -n "$running" ]; then
    state="${XDG_STATE_HOME:-$HOME/.local/state}/leukemia/update" latest=$running
    mkdir -p "$(dirname "$state")"
    tell() { echo "$1 $latest $(date +%s)" > "$state.$$" && mv -f "$state.$$" "$state"; }
    # Both programs may look at once. The second waits, then finds the work done.
    lock="$state.lock" tries=0
    until mkdir "$lock" 2>/dev/null; do
        if [ -n "$(find "$lock" -prune -mmin +15 2>/dev/null)" ]; then rmdir "$lock" 2>/dev/null || true; fi
        tries=$((tries + 1)); [ $tries -lt 300 ] || exit 1
        sleep 2
    done
    work='' told=''
    trap 'rm -rf "$work"; rmdir "$lock" 2>/dev/null || true; [ -n "$told" ] || tell failed' EXIT
    trap 'exit 130' INT TERM HUP
    latest=$(curl -fsSLo /dev/null -w '%{url_effective}' "$releases/latest")
    latest=${latest##*/v}
    case $latest in ''|*[!0-9.]*) latest=$running; exit 1 ;; esac
    if [ "$latest" = "$running" ]; then tell latest; told=1; exit 0; fi
    old=''
    for n in beil broteus; do
        if [ "$system" = Darwin ]; then place="$apps/$n.app/Contents/MacOS/$n"; else place="$home/bin/$n"; fi
        if [ ! -e "$place" ]; then eval "$n=0"; elif [ "$("$place" --version 2>/dev/null)" != "$n $latest" ]; then old=1; fi
    done
    if [ -z "$old" ]; then tell ready; told=1; exit 0; fi
    tell getting
    site=$releases/download/v$latest sdcc='' ffmpeg='' fonts=''
fi

printf '\n  %s%sleukemia%s  %sKeil and Proteus, but for every platform%s\n\n' "$bold" "$red" "$off" "$dim" "$off"
if [ -n "$ask" ]; then choose; fi
[ "$beil$broteus" != 00 ] || die "Nothing was ticked, so nothing was installed."

work=$(mktemp -d)
[ -n "$running" ] || trap 'rm -rf "$work"' EXIT
if [ -n "${LEUKEMIA_ARCHIVE:-}" ]; then
    cp "$LEUKEMIA_ARCHIVE" "$work/$archive"
else
    has curl || die "This needs curl."
    curl -fL --progress-bar -o "$work/$archive" "$site/$archive" || die "The download failed. Check your connection and try again."
    curl -fsSL -o "$work/sums" "$site/SHA256SUMS" || die "The checksums could not be downloaded."
    want=$(awk -v f="$archive" '$2 == f { print $1 }' "$work/sums")
    if has sha256sum; then got=$(sha256sum "$work/$archive"); else got=$(shasum -a 256 "$work/$archive"); fi
    if [ -z "$want" ] || [ "${got%% *}" != "$want" ]; then die "The download does not match its checksum. Try again."; fi
fi
tar -xzf "$work/$archive" -C "$work"
from="$work/leukemia"

mkdir -p "$home/labs" "$bin"
rm -rf "$home/templates" "$home/licenses"
cp -R "$from/templates" "$from/licenses" "$from/LICENSE" "$home/"
# Labs are copied once, so your changes survive an update.
for lab in "$from"/templates/*/; do
    name=$(basename "$lab")
    [ -e "$home/labs/$name" ] || cp -R "$home/templates/$name" "$home/labs/$name"
done

for n in beil broteus; do
    eval "on=\$$n"
    [ "$on" = 1 ] || continue
    if [ "$system" = Darwin ]; then
        mkdir -p "$apps"
        # Copied beside the old one first, so a full disk leaves that one whole.
        rm -rf "$apps/.$n.new"
        cp -R "$from/$n.app" "$apps/.$n.new"
        rm -rf "$apps/$n.app"
        mv "$apps/.$n.new" "$apps/$n.app"
        ln -sf "$apps/$n.app/Contents/MacOS/$n" "$bin/$n"
    else
        mkdir -p "$home/bin" "$data/applications" "$data/icons/hicolor/scalable/apps"
        # A program that is open cannot be overwritten, only replaced.
        for f in "$n" libwgpu_native.so; do cp "$from/bin/$f" "$home/bin/$f.new"; mv -f "$home/bin/$f.new" "$home/bin/$f"; done
        ln -sf "$home/bin/$n" "$bin/$n"
        cp "$from/icons/$n.svg" "$data/icons/hicolor/scalable/apps/"
        cat > "$data/applications/$n.desktop" <<END
[Desktop Entry]
Type=Application
Name=$n
Comment=8051 $(about $n | sed 's/^8051 //')
Exec="$home/bin/$n"
Path=$home
Icon=$n
StartupWMClass=$n
Categories=Development;Electronics;
Keywords=8051;
END
    fi
    done_ "$n"
done

if [ -n "$running" ]; then tell ready; told=1; exit 0; fi

# Helpers come from the system's own package manager.
packages=''
if [ -n "$sdcc$ffmpeg$fonts" ]; then say "${dim}Getting the helpers$off"; fi
for i in sdcc ffmpeg fonts; do
    eval "on=\$$i"
    [ "$on" = 1 ] || continue
    if [ $i = fonts ]; then
        if has pacman; then i=ttf-liberation; elif has apt-get; then i=fonts-liberation; else i=liberation-fonts; fi
    fi
    packages="$packages $i"
done
if [ -n "$packages" ]; then
    root=''; [ "$(id -u)" = 0 ] || root=sudo
    if has brew; then set -- brew install
    elif [ -x /opt/homebrew/bin/brew ]; then set -- /opt/homebrew/bin/brew install
    elif has pacman; then set -- $root pacman -S --needed --noconfirm
    elif has apt-get; then $root apt-get update -qq <$terminal >/dev/null 2>&1 || true; set -- $root apt-get install -y
    elif has dnf; then set -- $root dnf install -y
    elif has zypper; then set -- $root zypper install -y
    else set --; fi
    # shellcheck disable=SC2086
    if [ $# -gt 0 ] && "$@" $packages <$terminal >"$work/log" 2>&1; then
        done_ "${packages# }"
    else
        if [ -s "$work/log" ]; then tail -3 "$work/log" | sed 's/^/    /'; fi
        say "${gold}Still to install:$off$packages"
        if [ "$system" = Darwin ]; then say "Get Homebrew from https://brew.sh, then: brew install$packages"; fi
    fi
fi

printf '\n'
case ":$PATH:" in
    *":$bin:"*) ;;
    *) say "To use them from a terminal, add this to your shell's profile:"; say "  export PATH=\"\$HOME/.local/bin:\$PATH\""; printf '\n' ;;
esac
if [ "$broteus" = 1 ]; then first=broteus; else first=beil; fi
say "Open ${bold}$first${off} from your apps, or run ${bold}$first lab2${off}"
printf '\n'
}
