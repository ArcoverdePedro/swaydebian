#!/usr/bin/env bash
# Pos-instalacao unica: Git e login no GitHub. Rode depois do install.sh.
set -Eeuo pipefail

if (( EUID == 0 )); then
    echo "Execute com seu usuario normal." >&2
    exit 1
fi
command -v gh >/dev/null 2>&1 || { echo "gh nao encontrado: rode ./install.sh antes." >&2; exit 1; }
[[ -t 0 ]] || { echo "Rode em um terminal interativo." >&2; exit 1; }

if [[ -z "$(git config --global user.name || true)" ]]; then
    read -rp "Nome para o Git: " git_name
    [[ -n "$git_name" ]] && git config --global user.name "$git_name"
fi
if [[ -z "$(git config --global user.email || true)" ]]; then
    read -rp "E-mail do GitHub: " git_email
    [[ -n "$git_email" ]] && git config --global user.email "$git_email"
fi
git config --global init.defaultBranch main

if ! gh auth status >/dev/null 2>&1; then
    # Interativo: escolha colar um token ou login via codigo (abre a URL em outro aparelho).
    gh auth login --hostname github.com
fi
gh auth setup-git
gh auth status

echo
echo "Falta so entrar nas contas dos programas:"
echo "  VS Code:     icone de conta > Backup and Sync Settings > GitHub (traz as extensoes)"
echo "  Claude Code: execute 'claude' no terminal"
