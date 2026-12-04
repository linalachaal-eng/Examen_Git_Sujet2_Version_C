# Trouve le vrai Visual Studio Code (et pas Cursor ou un autre editeur qui installe aussi une commande "code").
_vers_unix() { if command -v cygpath >/dev/null 2>&1; then cygpath -u "$1" 2>/dev/null; else printf '%s' "$1"; fi; }
_vscode_trouver() {   # affiche le chemin du lanceur de VS Code, ou rien
  local d c
  for d in "$LOCALAPPDATA/Programs/Microsoft VS Code" "$PROGRAMFILES/Microsoft VS Code" "C:/Program Files/Microsoft VS Code" "C:/Program Files (x86)/Microsoft VS Code" \
           "$LOCALAPPDATA/Programs/Microsoft VS Code Insiders" "$PROGRAMFILES/Microsoft VS Code Insiders"; do
    [ -n "$d" ] || continue; d="$(_vers_unix "$d")"
    for c in "$d/bin/code" "$d/bin/code-insiders"; do [ -f "$c" ] && { printf '%s' "$c"; return 0; }; done
  done
  # sinon : la commande "code" du PATH, seulement si elle appartient bien a VS Code
  c="$(command -v code 2>/dev/null)"
  if [ -n "$c" ]; then
    case "$(printf '%s' "$c" | tr 'A-Z' 'a-z')" in
      *cursor*|*windsurf*|*vscodium*|*trae*) return 1 ;;
      *"microsoft vs code"*|*"/usr/"*|*"/snap/"*|*"/opt/"*) printf '%s' "$c"; return 0 ;;
    esac
  fi
  return 1
}
_vscode_ouvrir() {   # ouvre le dossier $1 dans VS Code
  local exe; exe="$(_vscode_trouver)" || return 1
  "$exe" "$1" >/dev/null 2>&1
}
