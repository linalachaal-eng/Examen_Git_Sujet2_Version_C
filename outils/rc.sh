# Environnement de l'examen (charge par demarrer.sh)
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; R="$KIT/reponses"
. "$KIT/outils/config.sh"
# Terminal ouvert dans le dossier avant l'identification (par exemple un nouveau terminal VS Code)
if [ ! -f "$R/etudiant.txt" ]; then exec bash "$KIT/demarrer.sh" -suite; fi
val() { sed -n "s/^$1=//p" "$R/etudiant.txt" 2>/dev/null | tail -1 | tr -d '\r'; }
NOM="$(val NOM)"; PRENOM="$(val PRENOM)"; GROUPE="$(val GROUPE)"; SUJET="$(val SUJET)"
. "$KIT/outils/sujets/$SUJET/pools.sh"
. "$KIT/outils/lib_variante.sh"
variante "$NOM" "$PRENOM"
export GIT_CONFIG_GLOBAL="$R/gitconfig" GIT_MERGE_AUTOEDIT=no
. "$KIT/outils/identite.sh"
. "$KIT/outils/global.sh"   # accepte git config user.name ="..." / user.email= "..."
HISTFILE="$R/historique.txt"; HISTSIZE=5000; HISTFILESIZE=5000; HISTTIMEFORMAT='%H:%M:%S '
shopt -s histappend
C_R=$'\e[31m'; C_G=$'\e[32m'; C_Y=$'\e[33m'; C_B=$'\e[36m'; C_0=$'\e[0m'; C_GR=$'\e[1m'

_now() { date +%s; }
_fin_epoch() { local p; p=$(sed -n 's/^PROLONGATION=//p' "$R/etudiant.txt" | awk '{s+=$1} END{print s+0}'); echo $(( $(val T0) + ($(val DUREE_MIN) + p) * 60 )); }
_limite() { [ "$MODE" != entrainement ] && [ "$(val DUREE_MIN)" -gt 0 ] 2>/dev/null; }
_reste() { _limite || return 0; local r=$(( $(_fin_epoch) - $(_now) )); if [ $r -gt 0 ]; then printf ' [reste %d min]' $(( (r + 59) / 60 )); else printf ' [temps ecoule]'; fi; }
_br() { local b; b=$(git symbolic-ref --short HEAD 2>/dev/null) && printf ' (%s)' "$b"; }
_ETIQ=examen; [ "$MODE" = entrainement ] && _ETIQ=entrainement
PS1='\[\e[32m\]$_ETIQ\[\e[0m\] \[\e[33m\]\W\[\e[36m\]`_br`\[\e[35m\]`_reste`\[\e[0m\]\n\$ '

_js() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
_ecrire_js() {   # donnees lues par la page d'examen
  local fin=0; _limite && fin=$(_fin_epoch)
  local rendu=0 code=""
  [ -f "$R/.termine" ] && { rendu=1; code="$(head -1 "$R/.termine")"; }
  { printf 'window.V={'
    printf '"NOM":"%s","PRENOM":"%s","GROUPE":"%s","SUJET":"%s","MODE":"%s",' "$(_js "$NOM")" "$(_js "$PRENOM")" "$(_js "$GROUPE")" "$SUJET" "$MODE"
    printf '"T0":%s,"FIN":%s,"RENDU":%s,"CODE":"%s",' "$(val T0)" "$fin" "$rendu" "$code"
    printf '"X":"%s","FX":"%s","Y":"%s","FY":"%s","C":"%s","M1":"%s","BC":"%s","LBR":"%s","FINAL":"%s"' "$X" "$FX" "$Y" "$FY" "$C" "$(_js "$M1")" "$BC" "$(_js "$LBR")" "$(_js "$FINAL")"
    printf '};\n'; } > "$R/variante.js"
}

aide() {
  echo "----------------------------------------------------------------"
  echo " $PRENOM $NOM - groupe $GROUPE"
  echo " Vous demarrez dans : travail   (le projet est dans travail/$P)"
  echo " Depot distant      : ../../distant/$P.git   (depuis travail/$P)"
  echo "----------------------------------------------------------------"
  echo " L'enonce est dans la page ouverte dans le navigateur."
  echo "   page      rouvrir la page"
  echo "   taches    afficher l'enonce ici, dans le terminal"
  echo "   qcm       repondre ici au QCM et aux questions de la page (si la page ne marche pas)"
  echo "   vscode    travailler dans Visual Studio Code"
  if [ "$MODE" = entrainement ]; then
    echo "   verifier  voir ce qui est reussi et ce qui manque"
    echo "   recommencer  tout effacer et repartir de zero"
  else
    echo "   rendre    rendre votre travail (une seule fois, a la fin)"
    echo "   recommencer  repartir de zero (l'ancien essai est garde)"
  fi
  echo "   aide      revoir ce message"
  echo "----------------------------------------------------------------"
}
taches() {
  local l k
  while IFS= read -r l || [ -n "$l" ]; do
    for k in X FX Y FY C M1 BC LBR FINAL; do l="${l//\{\{$k\}\}/${!k}}"; done
    printf '%s\n' "$l"
  done < "$KIT/outils/sujets/$SUJET/enonce.txt" | { command -v less >/dev/null 2>&1 && less -R -F -X || cat; }
}
page() {
  local f="$KIT/examen.html"
  if command -v cygpath >/dev/null 2>&1; then cmd //c start "" "$(cygpath -w "$f")" >/dev/null 2>&1 || explorer.exe "$(cygpath -w "$f")" >/dev/null 2>&1
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$f" >/dev/null 2>&1 &
  fi
  echo "Si la page ne s'ouvre pas : double-cliquez sur le fichier examen.html du dossier."
}
vscode() {   # travailler dans Visual Studio Code
  . "$KIT/outils/vscode.sh"
  _vscode_ouvrir "$KIT" || { echo "Visual Studio Code est introuvable sur ce poste. Continuez dans cette fenetre Git Bash."; return 1; }
  echo "VS Code s'ouvre. Dans son terminal Git Bash, tapez : bash demarrer.sh   (ou menu Terminal > Executer la tache > Demarrer l'examen)"
}
qcm() {   # secours : repondre au QCM dans le terminal si la page ne fonctionne pas
  [ -f "$KIT/outils/sujets/$SUJET/qcm.txt" ] || { echo "Pas de QCM ici."; return; }
  local i r old f="$R/qcm.txt"
  echo "Tapez a, b, c ou d. Entree seule = garder la reponse entre crochets."
  for i in $(sed -n 's/^@\([0-9][0-9]*\)$/\1/p' "$KIT/outils/sujets/$SUJET/qcm.txt"); do
    old=$(sed -n "s/^$i=//p" "$f" 2>/dev/null | tail -1)
    echo; awk -v q="@$i" '$0==q{p=1;next} /^@/{p=0} p' "$KIT/outils/sujets/$SUJET/qcm.txt"
    while :; do
      read -r -p "Votre reponse $i [${old:--}] : " r
      r=$(printf '%s' "$r" | tr 'ABCD' 'abcd' | tr -d ' ')
      [ -z "$r" ] && r="$old" && break
      [[ "$r" =~ ^[abcd]$ ]] && break
      echo "  Reponse invalide."
    done
    [ -n "$r" ] && { grep -v "^$i=" "$f" 2>/dev/null > "$f.tmp"; echo "$i=$r" >> "$f.tmp"; mv "$f.tmp" "$f"; }
  done
  if [ -z "$NOUVEAU" ]; then
  echo; echo "B1. Expliquez en deux phrases la difference entre Git et GitHub (une seule ligne, Entree pour finir)."
  old=$(cat "$R/b1_terminal.txt" 2>/dev/null)
  [ -n "$old" ] && echo "  Reponse actuelle : $old   (Entree seule = la garder)"
  read -r -p "> " r
  [ -n "$r" ] && printf '%s\n' "$r" > "$R/b1_terminal.txt"
  fi
  : > "$R/.qcm_terminal"
  echo "Reponses enregistrees."
}
_importer() {   # recupere les reponses enregistrees depuis la page (dossier Telechargements)
  local d f="" c up=""
  command -v cygpath >/dev/null 2>&1 && [ -n "$USERPROFILE" ] && up="$(cygpath -u "$USERPROFILE")"
  for d in "$up/Downloads" "$HOME/Downloads" "$up/Desktop" "$HOME/Desktop" "$KIT"; do
    [ -d "$d" ] || continue
    c=$(find "$d" -maxdepth 1 -type f -name "reponses_examen_$(val T0)*.txt" 2>/dev/null | while IFS= read -r x; do printf '%s\t%s\n' "$(date -r "$x" +%s)" "$x"; done | sort -rn | head -1 | cut -f2-)
    [ -n "$c" ] && { [ -z "$f" ] || [ "$c" -nt "$f" ]; } && f="$c"
  done
  [ -z "$f" ] && { [ -f "$R/.qcm_terminal" ] && [ -s "$R/qcm.txt" ] && return 0; return 1; }
  [ -f "$R/.qcm_terminal" ] && [ "$R/.qcm_terminal" -nt "$f" ] && return 0     # reponses du terminal plus recentes
  tr -d '\r' < "$f" > "$R/page.txt"
  grep -E '^([1-9]|1[0-9])=[abcd]$' "$R/page.txt" > "$R/qcm.txt"
  return 0
}
_hist_ailleurs() {   # commandes git tapees dans un terminal hors examen (filet de securite)
  local h up=""
  command -v cygpath >/dev/null 2>&1 && [ -n "$USERPROFILE" ] && up="$(cygpath -u "$USERPROFILE" 2>/dev/null)"
  for h in "$HOME/.bash_history" "$up/.bash_history"; do
    [ -f "$h" ] && grep -hE '^[[:space:]]*git ' "$h" 2>/dev/null
  done | sort -u > "$R/historique_autres.txt" 2>/dev/null
}
_demande_rendre() {   # la page a-t-elle demande le rendu ? (fichier enregistre depuis le navigateur)
  local d f up=""
  command -v cygpath >/dev/null 2>&1 && [ -n "$USERPROFILE" ] && up="$(cygpath -u "$USERPROFILE" 2>/dev/null)"
  for d in "$up/Downloads" "$HOME/Downloads" "$up/Desktop" "$HOME/Desktop" "$KIT"; do
    [ -d "$d" ] || continue
    for f in "$d"/reponses_examen_$(val T0)*.txt; do
      [ -f "$f" ] || continue
      head -3 "$f" 2>/dev/null | tr -d '\r' | grep -qx 'RENDRE=oui' && return 0
    done
  done
  return 1
}
_finaliser() {   # $1 = manuel | auto. Cree le fichier a rendre, une seule fois.
  mkdir "$R/.verrou" 2>/dev/null || return 1
  local n f code copie="non" dest
  history -a; _hist_ailleurs
  _global_off
  if [ -f "$R/.cfg_avant" ]; then
    while IFS=$'\t' read -r k v; do
      [ -n "$k" ] || continue
      if [ -n "$v" ]; then env -u GIT_CONFIG_GLOBAL git config --global "$k" "$v" >/dev/null 2>&1
      else env -u GIT_CONFIG_GLOBAL git config --global --unset "$k" >/dev/null 2>&1; fi
    done < "$R/.cfg_avant"
  fi
  _importer; local imp=$?
  { echo "FIN=$(date '+%Y-%m-%d %H:%M:%S')"; echo "TFIN=$(_now)"; echo "FIN_MODE=$1"; } >> "$R/etudiant.txt"
  n=$(printf '%s_%s' "$NOM" "$PRENOM" | LC_ALL=C tr -c 'A-Za-z0-9_\n' '-')
  f="$KIT/rendu_S${SUJET}_${n}.tar.gz"
  local base sec="" err="$KIT/.erreur_rendu.txt"; base="$(basename "$f" .tar.gz)"
  local bur=""; command -v cygpath >/dev/null 2>&1 && bur="$(cygpath -D 2>/dev/null)"
  [ -d "$bur" ] || bur="$HOME/Desktop"; [ -d "$bur" ] || bur="$HOME/Bureau"
  rm -f "$f" "${f%.gz}" "$err"
  # Option 1 : un seul fichier (on verifie qu'il est lisible ; 2e essai sans compression ; l'erreur exacte est gardee)
  ( cd "$KIT" && tar czf "$f" reponses travail distant ) 2>"$err"
  if ! { [ -s "$f" ] && tar tzf "$f" >/dev/null 2>>"$err"; }; then
    echo "--- 2e essai sans compression ($(date '+%H:%M:%S'))" >> "$err"; rm -f "$f"; f="${f%.gz}"
    ( cd "$KIT" && tar cf "$f" reponses travail distant ) 2>>"$err"
    { [ -s "$f" ] && tar tf "$f" >/dev/null 2>>"$err"; } || { rm -f "$f"; f=""; }
  fi
  [ -s "$err" ] && mv -f "$err" "$R/erreur_rendu.txt" 2>/dev/null; rm -f "$err"
  # Option 2 (secours) : si le fichier n'a pas pu etre cree, copie du dossier complet de l'etudiant
  if [ -z "$f" ]; then
    for sec in "$bur/${base}_DOSSIER" "$KIT/${base}_DOSSIER"; do
      mkdir -p "$sec" 2>/dev/null && cp -r "$KIT/reponses" "$KIT/travail" "$KIT/distant" "$sec/" 2>>"$R/erreur_rendu.txt" \
        && [ -f "$sec/reponses/etudiant.txt" ] && break
      sec=""
    done
  fi
  if [ -n "$f" ]; then code=$(sha256sum "$f" | cut -c1-8 | tr 'a-f' 'A-F')
  else code=$(cat "$R/etudiant.txt" "$R/historique.txt" 2>/dev/null | sha256sum | cut -c1-8 | tr 'a-f' 'A-F'); fi
  # Copie bien visible sur le Bureau (facile a ramasser avec une cle USB)
  [ -n "$f" ] && [ -d "$bur" ] && [ "$(dirname "$f")" != "$bur" ] && cp "$f" "$bur/" 2>/dev/null
  if [ -n "$DOSSIER_PARTAGE" ]; then
    dest="$DOSSIER_PARTAGE"; command -v cygpath >/dev/null 2>&1 && dest="$(cygpath -u "$DOSSIER_PARTAGE" 2>/dev/null)"
    if [ -d "$dest" ]; then
      if [ -n "$f" ]; then cp "$f" "$dest/" 2>/dev/null && copie="oui"
      elif [ -n "$sec" ]; then cp -r "$sec" "$dest/" 2>/dev/null && copie="oui"; fi
    fi
  fi
  { echo "$code"; echo "${f:-$sec}"; echo "$copie"; echo "$imp"; echo "${sec:+secours}"; } > "$R/.termine"
  _ecrire_js
  return 0
}
_ecran_fin() {
  local code f copie imp
  local sec; { read -r code; read -r f; read -r copie; read -r imp; read -r sec; } < "$R/.termine"
  clear 2>/dev/null
  echo "${C_GR}=================================================="
  echo "   EXAMEN TERMINE - votre travail est rendu"
  echo "==================================================${C_0}"
  echo "  Etudiant        : $PRENOM $NOM - groupe $GROUPE"
  echo "  Code de rendu   : ${C_GR}${code:0:4}-${code:4:4}${C_0}   (donnez ce code a l'enseignante)"
  if [ "$sec" = secours ]; then
    echo "  Fichier         : ${C_R}non cree sur ce poste - copie de secours du dossier : $(basename "$f")${C_0}"
    [ -n "$f" ] || echo "  ${C_R}La copie de secours a aussi echoue : NE TOUCHEZ A RIEN et appelez l'enseignante.${C_0}"
  else echo "  Fichier         : $(basename "$f")"; fi
  if [ "$copie" = oui ]; then echo "  Envoi           : ${C_G}copie dans le dossier de l'enseignante${C_0}"
  elif [ -n "$DOSSIER_PARTAGE" ]; then echo "  Envoi           : ${C_R}dossier partage inaccessible - l'enseignante ramassera le fichier${C_0}"
  else echo "  Envoi           : l'enseignante ramassera le fichier sur ce poste"; fi
  [ "$imp" != 0 ] && echo "  ${C_R}Attention : aucune reponse de la page n'a ete trouvee (QCM et partie B).${C_0}"
  echo "  Etat            : ${C_R}examen termine - plus aucune commande n'est acceptee${C_0}"
  echo; echo "  Ne fermez pas cette fenetre. Appelez l'enseignante."
}
_bloquer() {   # ecran de fin : plus aucune commande n'est acceptee
  trap '' INT TSTP QUIT
  local l
  while [ -f "$R/.termine" ]; do
    _ecran_fin
    IFS= read -r l || exit 0     # fenetre fermee ou entree terminee
    [ "$l" = prolonger ] && prolonger
  done
  trap - INT TSTP QUIT
  _veilleur; clear 2>/dev/null; aide
}
_veilleur() {   # rend le travail a la fin du temps, ou quand la page le demande
  [ "$MODE" = entrainement ] && return 0
  ( ( trap '' INT TSTP
      while [ ! -f "$R/.termine" ] && [ -f "$R/etudiant.txt" ]; do
        if _limite && [ "$(_now)" -ge $(( $(_fin_epoch) + 20 )) ]; then
          _finaliser auto && printf '\n%s\n' "${C_R}${C_GR}*** TEMPS ECOULE : votre travail a ete rendu automatiquement. Appuyez sur Entree. ***${C_0}"
          break
        fi
        if _demande_rendre; then
          _finaliser manuel && printf '\n%s\n' "${C_G}${C_GR}*** Examen rendu depuis la page. Appuyez sur Entree. ***${C_0}"
          break
        fi
        sleep 2
      done ) & ) 2>/dev/null
}
_garde_fous() {   # erreurs frequentes signalees tout de suite
  local un ue
  local mauvais=""; [ -d "$KIT/travail/.git" ] && mauvais="$KIT/travail"; [ -d "$KIT/.git" ] && mauvais="$KIT"
  if [ -n "$mauvais" ] && [ ! -f "$R/.av_depot" ]; then
    : > "$R/.av_depot"
    echo "${C_R}${C_GR}*** ATTENTION : le depot Git a ete cree dans le dossier ${mauvais##*/}, pas dans $P. ***${C_0}"
    echo "    (dans VS Code, n'utilisez pas le bouton 'Initialiser le depot' : tapez git init dans le dossier $P)"
    echo "    Rien de ce que vous ferez ne sera reconnu. Pour corriger, tapez :"
    echo "      rm -rf \"$mauvais/.git\""
    echo "      cd \"$KIT/travail/$P\""
    echo "    puis recommencez la tache A1."
  fi
  if [ ! -f "$R/.av_id" ]; then
    un=$(git config --global user.name 2>/dev/null); ue=$(git config --global user.email 2>/dev/null)
    if [ -n "$un$ue" ] && { [ "$un" = "=" ] || [ "${un#=}" != "$un" ] || [ "${ue#=}" != "$ue" ] || { [ -n "$ue" ] && [ "${ue#*@}" = "$ue" ]; }; }; then
      : > "$R/.av_id"
      echo "${C_R}${C_GR}*** ATTENTION : votre nom ou votre e-mail Git est mal enregistre (nom=$un, e-mail=$ue). ***${C_0}"
      echo "    La bonne syntaxe est, sans signe = :"
      echo "      git config --global user.name \"Prenom Nom\""
      echo "      git config --global user.email \"adresse@exemple.com\""
    fi
  fi
}
_JN=""; _JWD=""
PS0='${_JT:=}'   # marque "une commande vient d'etre tapee" (sans lancer de programme) ; rien ne s'affiche
_journal() {   # reponses/journal.txt : heure, dossier, resultat et texte de chaque commande tapee
  local st="$1" h n c ou wd="${_JWD:-$PWD}"
  _JWD="$PWD"
  [ -z "${_JT+x}" ] && return 0; unset _JT          # rien n'a ete tape depuis la derniere invite
  h="$(HISTTIMEFORMAT= history 1)"
  [[ "$h" =~ ^[[:space:]]*([0-9]+)[[:space:]]+(.*)$ ]] || return 0
  n="${BASH_REMATCH[1]}"; c="${BASH_REMATCH[2]}"
  [ "$n" = "$_JN" ] && return 0; _JN="$n"
  ou="${wd#"$KIT"/}"; [ "$wd" = "$KIT" ] && ou="."
  if [ "$st" = 0 ]; then st="OK"; else st="ERREUR($st)"; fi
  printf '%(%s)T\t%(%H:%M:%S)T\t%s\t%s\t%s\n' -1 -1 "$ou" "$st" "$c" >> "$R/journal.txt" 2>/dev/null
}
_tick() {   # avant chaque invite de commande
  local st=$?
  history -a; _journal "$st"
  case "$(HISTTIMEFORMAT= history 1)" in *" git "*) _garde_fous;; esac
  [ -f "$R/.termine" ] && { _bloquer; return; }
  _limite || return 0
  local r=$(( $(_fin_epoch) - $(_now) ))
  if [ $r -le 120 ] && [ ! -f "$R/.avert2" ]; then : > "$R/.avert2"; : > "$R/.avert10"; echo "${C_R}${C_GR}*** Il reste moins de 2 minutes. Enregistrez vos reponses dans la page. ***${C_0}"
  elif [ $r -le 600 ] && [ ! -f "$R/.avert10" ]; then : > "$R/.avert10"; echo "${C_Y}${C_GR}*** Il reste moins de 10 minutes. ***${C_0}"; fi
}
PROMPT_COMMAND='_tick'
rendre() {
  [ "$MODE" = entrainement ] && { echo "En entrainement, il n'y a rien a rendre. Utilisez : verifier"; return; }
  local r
  [ -f "$R/.termine" ] && { echo "${C_R}Votre examen est deja rendu : la commande rendre est desactivee.${C_0}"; _bloquer; return; }
  if ! _importer; then
    echo "${C_R}ATTENTION : aucune reponse enregistree depuis la page n'a ete trouvee.${C_0}"
    echo "Dans la page, cliquez sur le bouton vert 'Enregistrer mes reponses', puis retapez : rendre"
    read -r -p "Rendre quand meme, sans le QCM ni la partie B ? (o/n) : " r
    [ "$r" = o ] || [ "$r" = O ] || { echo "Annule."; return; }
  else echo "Reponses de la page trouvees : $(grep -c . "$R/qcm.txt") sur $(grep -c '^@[0-9]' "$KIT/outils/sujets/$SUJET/qcm.txt")."; fi
  echo "Apres avoir rendu, vous ne pourrez plus rien modifier."
  read -r -p "Rendre votre travail maintenant ? (o/n) : " r
  [ "$r" = o ] || [ "$r" = O ] || { echo "Annule."; return; }
  history -a
  if _finaliser manuel; then _bloquer
  else echo "${C_R}Votre examen est deja rendu : la commande rendre est desactivee.${C_0}"; _bloquer; fi
}
prolonger() {   # reserve a l'enseignante
  local code m
  read -r -s -p "Code enseignante : " code; echo
  [ -n "$HASH_PROF" ] && [ "$(printf '%s' "$code" | sha256sum | cut -c1-64)" = "$HASH_PROF" ] || { echo "Code incorrect."; sleep 1; return 1; }
  read -r -p "Minutes a ajouter (1 a 120) : " m
  [[ "$m" =~ ^[0-9]+$ ]] && [ "$m" -ge 1 ] && [ "$m" -le 120 ] || { echo "Valeur invalide."; sleep 1; return 1; }
  local reste=$(( $(_fin_epoch) - $(_now) )); [ $reste -lt 0 ] && m=$(( m + (-reste + 59) / 60 ))   # le temps ajoute compte a partir de maintenant
  echo "PROLONGATION=$m" >> "$R/etudiant.txt"
  rm -f "$R/.termine" "$R/.avert2" "$R/.avert10"; rmdir "$R/.verrou" 2>/dev/null; _global_on
  _ecrire_js
  echo "Temps ajoute. Nouvelle fin : $(date -d "@$(_fin_epoch)" '+%H:%M' 2>/dev/null)"; sleep 2
}
if [ "$MODE" = entrainement ]; then
  . "$KIT/outils/lib_verif.sh"
  verifier() {
    G="$KIT/travail/$P"; D="$KIT/distant/$P.git"; HIST="$R/historique.txt"; GCONF="$R/gitconfig"; history -a
    titre() { echo; echo "${C_GR}$1${C_0}"; }
    ok() { echo "  ${C_G}[reussi]${C_0}  $1"; }; ko() { echo "  ${C_R}[a faire]${C_0} $1"; }
    verifier_git
    local t=$((a1+a2+a3+a4+a5+a6+b1))
    echo; echo "${C_GR}Score : $(awk -v q=$t 'BEGIN{printf "%.2f", q/4}') / 10${C_0}"
    [ $t = 40 ] && echo "${C_G}Bravo, tout est reussi !${C_0}"
  }
  recommencer() {
    local r; read -r -p "Tout effacer et repartir de zero ? (o/n) : " r
    [ "$r" = o ] || [ "$r" = O ] || return
    cd "$KIT" && rm -rf "$KIT/travail/$P" "$KIT/distant/$P.git" && cp -r "$KIT/outils/sujets/$SUJET/fichiers" "$KIT/travail/$P"
    git init -q --bare "$KIT/distant/$P.git"; git --git-dir="$KIT/distant/$P.git" symbolic-ref HEAD refs/heads/main
    printf '[init]\n\tdefaultBranch = main\n[pull]\n\trebase = false\n[core]\n\teditor = true\n[safe]\n\tdirectory = *\n' > "$R/gitconfig"
    : > "$R/historique.txt"; history -c; cd "$KIT/travail"; echo "C'est reparti."
  }
else
  recommencer() {   # mode examen : repartir de zero ; l'ancien essai est garde dans le rendu (non note)
    local r n a k
    echo "${C_R}ATTENTION : le projet $P et le depot distant vont revenir a leur etat de depart.${C_0}"
    echo "Tous vos commits et toutes vos branches seront effaces : vous reprendrez a la tache A1."
    echo "Restent conserves : vos reponses de la page, votre nom et votre e-mail, l'historique de vos commandes."
    echo "L'ancien essai est garde dans votre rendu pour l'enseignante."
    read -r -p "Pour confirmer, tapez OUI en majuscules (autre chose = annuler) : " r
    [ "$r" = OUI ] || { echo "Annule : rien n'a ete efface."; return 0; }
    n=1; while [ -e "$R/essais/essai_$n" ]; do n=$((n+1)); done; a="$R/essais/essai_$n"
    mkdir -p "$a"; cd "$KIT" || return 1
    for k in 1 2 3; do [ -e "$KIT/travail/$P" ] || break; mv "$KIT/travail/$P" "$a/travail_$P" 2>/dev/null || sleep 1; done
    if [ -e "$KIT/travail/$P" ]; then
      rmdir "$a" 2>/dev/null; cd "$KIT/travail/$P" 2>/dev/null
      echo "${C_R}Impossible de deplacer le dossier $P : fermez VS Code et l'explorateur de fichiers ouverts sur ce dossier, puis retapez recommencer.${C_0}"; return 1
    fi
    for k in 1 2 3; do [ -e "$KIT/distant/$P.git" ] || break; mv "$KIT/distant/$P.git" "$a/distant_$P.git" 2>/dev/null || sleep 1; done
    [ -e "$KIT/distant/$P.git" ] && rm -rf "$KIT/distant/$P.git"
    cp -r "$KIT/outils/sujets/$SUJET/fichiers" "$KIT/travail/$P"
    git init -q --bare "$KIT/distant/$P.git"; git --git-dir="$KIT/distant/$P.git" symbolic-ref HEAD refs/heads/main
    echo "RECOMMENCE=$(date '+%H:%M:%S')" >> "$R/etudiant.txt"
    cd "$KIT/travail"; echo "${C_G}C'est reparti depuis le debut (essai $((n+1))). Reprenez a la tache A1, dans le dossier travail.${C_0}"
  }
fi
_ecrire_js
[ -f "$KIT/examen.html" ] || cp "$KIT/outils/sujets/$SUJET/examen.html" "$KIT/examen.html"
# Comme dans le sujet papier : on demarre dans le dossier parent de $P tant que le depot n'existe pas.
if [ -d "$KIT/travail/$P/.git" ]; then cd "$KIT/travail/$P" 2>/dev/null || cd "$KIT/travail" 2>/dev/null || cd "$KIT"
else cd "$KIT/travail" 2>/dev/null || cd "$KIT"; fi
if [ -f "$R/.termine" ]; then _bloquer
else
  # temps deja depasse au (re)lancement : rendu immediat
  if _limite && [ "$(_now)" -ge $(( $(_fin_epoch) + 20 )) ]; then _finaliser auto; _bloquer
  else
    clear 2>/dev/null; aide
    _limite && echo " Fin de l'examen a $(date -d "@$(_fin_epoch)" '+%H:%M' 2>/dev/null) : le travail sera rendu automatiquement."
    [ -f "$R/.page_ouverte" ] || { : > "$R/.page_ouverte"; page; }
    _veilleur
  fi
fi
