# Reglages Git temporaires dans la configuration globale du poste, pour que les outils qui ne passent pas
# par le terminal de l'examen (panneau "Controle de code source" de VS Code) fonctionnent et soient enregistres :
#  - journal des commandes Git (trace2, format evenements : arguments exacts + programme qui a lance Git) ;
#  - la configuration de l'examen (nom, e-mail, branche main...) est incluse pour les depots du dossier travail.
# Tout est retire au rendu (_global_off).
_chemin_win() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1" 2>/dev/null || printf '%s' "$1"; else printf '%s' "$1"; fi; }
_g0() { env -u GIT_CONFIG_GLOBAL git config --global "$@" >/dev/null 2>&1; }
_global_on() {
  local tr inc trv
  tr="$(_chemin_win "$R/trace_git.txt")"; inc="$(_chemin_win "$R/gitconfig")"; trv="$(_chemin_win "$KIT/travail")"
  _g0 --unset trace2.normalTarget; _g0 --unset trace2.normalBrief      # anciennes versions du kit
  _g0 trace2.eventTarget "$tr"; _g0 trace2.eventBrief false   # false : garde l'heure de chaque action
  _g0 "includeIf.gitdir/i:$trv/.path" "$inc"
  printf '%s\n' "includeIf.gitdir/i:$trv/.path" > "$R/.cle_include"
}
_global_off() {
  _g0 --unset trace2.eventTarget; _g0 --unset trace2.eventBrief
  _g0 --unset trace2.normalTarget; _g0 --unset trace2.normalBrief
  [ -f "$R/.cle_include" ] && _g0 --unset "$(head -1 "$R/.cle_include")"
}
