# Tolerance pour git config user.name / user.email ecrits avec un signe = (erreur frequente) :
#   git config --global user.name ="Prenom Nom"     git config --global user.email= "mail"
#   git config --global user.name = "Prenom Nom"    git config --global user.email=mail
# La commande est corrigee avant d'etre passee a Git, et la bonne syntaxe est affichee.
git() {
  if [ "$1" != config ]; then command git "$@"; return; fi
  local a=("$@") out=() i=0 n=${#a[@]} corr=0 k v nc
  nc=$(shopt -p nocasematch); shopt -s nocasematch
  while [ $i -lt $n ]; do
    k="${a[$i]}"
    if [[ "$k" =~ ^(user\.(name|email))[[:space:]]*=[[:space:]]*(.*)$ ]]; then        # user.email= mail / user.email=mail
      k="${BASH_REMATCH[1]}"; v="${BASH_REMATCH[3]}"
      if [ -z "$v" ] && [ $((i+1)) -lt $n ]; then i=$((i+1)); v="${a[$i]}"; fi
      out+=("$k" "$v"); corr=1
    elif [[ "$k" =~ ^user\.(name|email)$ ]] && [ $((i+1)) -lt $n ] && [ "${a[$((i+1))]:0:1}" = "=" ]; then
      v="${a[$((i+1))]}"; i=$((i+1))
      if [ "$v" = "=" ] && [ $((i+1)) -lt $n ]; then i=$((i+1)); v="${a[$i]}"     # user.name = "Prenom Nom"
      else v="${v#=}"; v="${v#"${v%%[![:space:]]*}"}"; fi                          # user.name ="Prenom Nom"
      out+=("$k" "$v"); corr=1
    else out+=("$k"); fi
    i=$((i+1))
  done
  eval "$nc"
  if [ $corr = 1 ]; then
    printf '%s\n' "${C_Y:-}Attention : pas de signe = dans git config. Votre commande a ete corrigee en :${C_0:-}" \
                  "    git ${out[*]:0:${#out[@]}-1} \"${out[${#out[@]}-1]}\"" \
                  "  La bonne syntaxe est :  git config --global user.name \"Prenom Nom\"" >&2
    [ -n "$R" ] && printf '%s\t%s\n' "$(date '+%H:%M:%S')" "git $*" >> "$R/identite_corrigee.txt" 2>/dev/null
  fi
  command git "${out[@]}"
}
