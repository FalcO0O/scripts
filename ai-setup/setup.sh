#!/usr/bin/env bash
# Sets up rules globally or in a local project directory.
# Run with bash (not sh).

set -e

# 1. Locate AGENTS.md (locally if cloned, or fetch from GitHub if pasted into terminal)
local_source=""
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"

if [ -n "$script_dir" ] && [ -f "$script_dir/AGENTS.md" ]; then
    local_source="$script_dir/AGENTS.md"
elif [ -f "./ai-setup/AGENTS.md" ]; then
    local_source="./ai-setup/AGENTS.md"
elif [ -f "./AGENTS.md" ]; then
    local_source="./AGENTS.md"
fi

printf '\n=== AI Rules Setup ===\n'
printf '1) Global (Antigravity, Claude Code, Codex, OpenCode)\n'
printf '2) Local project directory\n'
read -rp "Select [1/2, default: 1]: " choice </dev/tty
choice=${choice:-1}

targets=()
if [ "$choice" = "2" ]; then
    read -rp "Target directory [default: .]: " target_dir </dev/tty
    target_dir=${target_dir:-.}
    if [ ! -d "$target_dir" ]; then
        printf '\n[!] Directory does not exist: %s\n' "$target_dir" >&2
        exit 1
    fi
    dest_dir="$(cd "$target_dir" && pwd)"
    targets+=("$dest_dir/AGENTS.md")
else
    targets+=(
        "$HOME/.gemini/AGENTS.md"
        "$HOME/.claude/CLAUDE.md"
        "$HOME/.codex/AGENTS.md"
        "$HOME/.config/opencode/AGENTS.md"
    )
fi

temp_file=""
cleanup() {
    if [ -n "$temp_file" ] && [ -f "$temp_file" ]; then
        rm -f "$temp_file"
    fi
}
trap cleanup EXIT

source_file="$local_source"
if [ -z "$source_file" ]; then
    url="https://raw.githubusercontent.com/FalcO0O/scripts/master/ai-setup/AGENTS.md"
    temp_file="$(mktemp)"
    printf 'Downloading AGENTS.md from GitHub...\n'
    curl -fsSL "$url" -o "$temp_file"
    source_file="$temp_file"
fi

installed=()
for dest_file in "${targets[@]}"; do
    dest_dir="$(dirname "$dest_file")"
    if [ ! -d "$dest_dir" ]; then
        mkdir -p "$dest_dir"
        printf '[+] Created directory: %s\n' "$dest_dir"
    fi

    if [ -f "$dest_file" ] || [ -L "$dest_file" ]; then
        printf '\n[!] File already exists: %s\n' "$dest_file"
        read -rp "Overwrite? [y/N]: " overwrite </dev/tty
        overwrite=${overwrite:-n}
        case "$overwrite" in
            [yY]*)
                cp "$dest_file" "$dest_file.bak"
                printf '[i] Backup created at: %s.bak\n' "$dest_file"
                ;;
            *)
                printf '[i] Skipped: %s\n' "$dest_file"
                continue
                ;;
        esac
    fi

    cp "$source_file" "$dest_file"
    installed+=("$dest_file")
done

if [ "${#installed[@]}" -eq 0 ]; then
    printf '\n[i] Cancelled - no files modified.\n'
    exit 0
fi

printf '\n[+] Done! Installed rules to:\n'
for path in "${installed[@]}"; do
    printf '    %s\n' "$path"
done

if [ "$choice" != "2" ] && [ -f "$HOME/.gemini/GEMINI.md" ]; then
    printf '\n[!] Legacy file detected: %s (remove it to avoid duplicate/conflicting rules).\n' "$HOME/.gemini/GEMINI.md"
fi
exit 0
