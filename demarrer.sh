#!/bin/bash
# Lancement de l'examen (appele par DEMARRER_EXAMEN.bat, ou a la main : bash demarrer.sh)
KIT="$(cd "$(dirname "$0")" && pwd)"; R="$KIT/reponses"
. "$KIT/outils/config.sh"
hash_de() { printf '%s' "$1" | sha256sum | cut -c1-64; }
pause_fin() { echo; read -r -p "Appuyez sur Entree pour fermer." _; exit "${1:-1}"; }
command -v git >/dev/null 2>&1 || { echo "ERREUR : Git n'est pas installe sur ce poste. Appelez l'enseignante."; pause_fin; }
command -v sha256sum >/dev/null 2>&1 || { echo "ERREUR : outil sha256sum introuvable. Appelez l'enseignante."; pause_fin; }
. "$KIT/outils/vscode.sh"
_ouvrir_page() {
  local f="$KIT/examen.html"
  if command -v cygpath >/dev/null 2>&1; then cmd //c start "" "$(cygpath -w "$f")" >/dev/null 2>&1 || explorer.exe "$(cygpath -w "$f")" >/dev/null 2>&1
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$f" >/dev/null 2>&1 &
  fi
}
_js_ident() {   # etat lu par la page : formulaire d'identification
  local dem=false; [ -n "$HASH_DEBUT" ] && dem=true
  local vsc=false; [ "$TERM_PROGRAM" != vscode ] && [ -n "$(_vscode_trouver)" ] && vsc=true
  printf 'window.V={"ETAT":"identification","SUJET":"%s","MODE":"%s","CODE_DEMANDE":%s,"VSCODE":%s,"ERREUR":"%s"};\n' "$SUJET" "$MODE" "$dem" "$vsc" "${1:-}" > "$R/variante.js"
}
_DOSSIERS_DEBUT=()
_preparer_dossiers() {   # dossiers ou le navigateur enregistre le formulaire (calcule une seule fois)
  local d up=""
  command -v cygpath >/dev/null 2>&1 && [ -n "$USERPROFILE" ] && up="$(cygpath -u "$USERPROFILE" 2>/dev/null)"
  for d in "$up/Downloads" "$HOME/Downloads" "$up/Desktop" "$HOME/Desktop" "$KIT"; do
    [ -d "$d" ] && _DOSSIERS_DEBUT+=("$d")
  done
}
_fichier_debut() {   # formulaire envoye par la page : uniquement des commandes internes de bash (rapide)
  local d c
  for d in "${_DOSSIERS_DEBUT[@]}"; do
    for c in "$d"/debut_examen*.txt; do
      [ -f "$c" ] && [ "$c" -nt "$R/.lance" ] && { FDEBUT="$c"; return 0; }
    done
  done
  return 1
}
_identification_terminal() {
  local ok essai
  if [ "$MODE" != entrainement ] && [ -n "$HASH_DEBUT" ]; then
    ok=0
    for essai in 1 2 3 4 5; do
      read -r -s -p "Code de demarrage (donne par l'enseignante) : " code; echo
      [ "$(hash_de "$code")" = "$HASH_DEBUT" ] && { ok=1; break; }
      echo "  Code incorrect."
    done
    [ $ok = 1 ] || { echo "Trop d'essais. Appelez l'enseignante."; pause_fin; }
  fi
  NOM=""; PRENOM=""; GROUPE=""
  while :; do
    while [ -z "$NOM" ]; do read -r -p "Nom : " NOM; done
    while [ -z "$PRENOM" ]; do read -r -p "Prenom : " PRENOM; done
    while [ -z "$GROUPE" ]; do read -r -p "Groupe : " GROUPE; done
    echo; echo "  $PRENOM $NOM - groupe $GROUPE"
    read -r -p "C'est correct ? (o/n) : " rep
    [ "$rep" = o ] || [ "$rep" = O ] && break
    NOM=""; PRENOM=""; GROUPE=""
  done
}
if [ ! -f "$R/etudiant.txt" ]; then
  mkdir -p "$R"; : > "$R/.lance"
  cp "$KIT/outils/sujets/$SUJET/examen.html" "$KIT/examen.html" 2>/dev/null
  _js_ident ""; _ouvrir_page; _preparer_dossiers
  clear 2>/dev/null
  echo "=================================================="
  if [ "$MODE" = entrainement ]; then echo "   ENTRAINEMENT GIT"; else echo "   EXAMEN - Outils de travail collaboratif"; fi
  echo "=================================================="
  echo
  echo "  La page d'examen s'ouvre dans le navigateur."
  echo "  Entrez-y votre nom, votre prenom et votre groupe, puis cliquez"
  echo "  sur \"Commencer l'examen\"."
  echo
  echo "  Si la page ne s'ouvre pas : double-cliquez sur examen.html dans ce"
  echo "  dossier, ou tapez  ici  puis Entree pour vous identifier ici."
  echo
  echo "  En attente..."
  NOM=""; PRENOM=""; GROUPE=""
  while [ -z "$NOM" ]; do
    f=""; _fichier_debut && f="$FDEBUT"
    if [ -n "$f" ]; then
      lu_nom="$(sed -n 's/^NOM=//p' "$f" | head -1 | tr -d '\r')"
      lu_pre="$(sed -n 's/^PRENOM=//p' "$f" | head -1 | tr -d '\r')"
      lu_grp="$(sed -n 's/^GROUPE=//p' "$f" | head -1 | tr -d '\r')"
      lu_code="$(sed -n 's/^CODE=//p' "$f" | head -1 | tr -d '\r')"
      lu_outil="$(sed -n 's/^OUTIL=//p' "$f" | head -1 | tr -d '\r')"
      rm -f "${f%/*}"/debut_examen*.txt 2>/dev/null
      if [ "$MODE" != entrainement ] && [ -n "$HASH_DEBUT" ] && [ "$(hash_de "$lu_code")" != "$HASH_DEBUT" ]; then
        echo "  Code de demarrage incorrect (saisi dans la page). En attente..."; _js_ident code; continue
      fi
      [ -n "$lu_nom" ] && [ -n "$lu_pre" ] && [ -n "$lu_grp" ] || { echo "  Formulaire incomplet. En attente..."; continue; }
      NOM="$lu_nom"; PRENOM="$lu_pre"; GROUPE="$lu_grp"
      echo "  Recu : $PRENOM $NOM - groupe $GROUPE"
      : > "$R/.page_ouverte"   # la page est deja ouverte : rc.sh ne doit pas en ouvrir une deuxieme
      case "$lu_outil" in
        vscode) : > "$R/.choix"
          _vscode_ouvrir "$KIT"
          echo; echo "  Visual Studio Code s'ouvre sur le dossier de l'examen."
          echo "    - S'il demande de faire confiance au dossier, ou d'autoriser les taches : repondez Oui."
          echo "    - L'examen demarre dans son terminal. Sinon : menu Terminal > Executer la tache > Demarrer l'examen."
          echo "    - Cette fenetre-ci reste utilisable : vous pouvez taper vos commandes ici ou dans VS Code."; echo;;
        gitbash) : > "$R/.choix";;
      esac
    else
      read -t 0.4 -r rep; st=$?
      [ $st -eq 1 ] && sleep 0.4
      case "$rep" in ici|ICI|Ici) _identification_terminal;; esac
    fi
  done
  . "$KIT/outils/sujets/$SUJET/pools.sh"
  mkdir -p "$R" "$KIT/travail" "$KIT/distant"
  : > "$R/.debut"
  cp -r "$KIT/outils/sujets/$SUJET/fichiers" "$KIT/travail/$P"
  git init -q --bare "$KIT/distant/$P.git"
  git --git-dir="$KIT/distant/$P.git" symbolic-ref HEAD refs/heads/main
  printf '[init]\n\tdefaultBranch = main\n[pull]\n\trebase = false\n[core]\n\teditor = true\n[safe]\n\tdirectory = *\n' > "$R/gitconfig"
  { echo "NOM=$NOM"; echo "PRENOM=$PRENOM"; echo "GROUPE=$GROUPE"; echo "SUJET=$SUJET"; echo "MODE=$MODE"
    echo "POSTE=${COMPUTERNAME:-$(hostname 2>/dev/null)}"; echo "DEBUT=$(date '+%Y-%m-%d %H:%M:%S')"; echo "T0=$(date +%s)"; echo "DUREE_MIN=$DUREE_MIN"; } > "$R/etudiant.txt"
fi
if [ "${1:-}" != "-suite" ] && [ ! -f "$R/.choix" ] && [ ! -f "$R/.termine" ] && [ "$TERM_PROGRAM" != vscode ] && [ -n "$(_vscode_trouver)" ]; then
  echo; echo "Ou voulez-vous taper vos commandes Git ?"
  echo "   1 = ici, dans cette fenetre Git Bash"
  echo "   2 = dans Visual Studio Code (terminal Git Bash integre)"
  read -r -p "Votre choix (1 ou 2) : " ch; : > "$R/.choix"
  if [ "$ch" = 2 ]; then
    _vscode_ouvrir "$KIT"
    echo; echo "Visual Studio Code s'ouvre sur le dossier de l'examen."
    echo "  - Si on vous demande de faire confiance au dossier, ou d'autoriser les taches : repondez Oui."
    echo "  - L'examen demarre dans le terminal de VS Code. Sinon : menu Terminal > Executer la tache > Demarrer l'examen,"
    echo "    ou ouvrez un terminal Git Bash dans VS Code et tapez : bash demarrer.sh"
    echo "  - Cette fenetre-ci reste utilisable aussi : vous pouvez taper vos commandes ici ou dans VS Code."
    read -r -p "Appuyez sur Entree pour continuer." _
  fi
fi
# Journal des actions Git et configuration de l'examen visibles aussi par le panneau graphique de VS Code.
. "$KIT/outils/global.sh"; _global_on
# Memes reglages que dans l'examen pour les outils qui ne passent pas par notre terminal (VS Code).
if [ ! -f "$R/.cfg_avant" ]; then
  : > "$R/.cfg_avant"
  for kv in "init.defaultBranch=main" "pull.rebase=false"; do
    k="${kv%%=*}"; v="${kv#*=}"
    old="$(env -u GIT_CONFIG_GLOBAL git config --global --get "$k" 2>/dev/null)"
    printf '%s\t%s\n' "$k" "$old" >> "$R/.cfg_avant"
    env -u GIT_CONFIG_GLOBAL git config --global "$k" "$v" >/dev/null 2>&1
  done
fi

exec bash --rcfile "$KIT/outils/rc.sh" -i
