# Variante individuelle : calculee a partir du nom et du prenom (meme calcul cote etudiant et cote correction).
# Les tableaux POOL_* du sujet doivent etre charges avant.
variante() {   # variante "<nom>" "<prenom>"
  [ -n "$FIXE" ] && return 0   # sujet a noms fixes (identique au papier)
  local h i j k nf
  h=$(printf '%s|%s' "$1" "$2" | LC_ALL=C tr 'A-Z' 'a-z' | LC_ALL=C tr -d ' \t\r\n' | sha256sum | cut -c1-16)
  local n1=$((16#${h:0:4})) n2=$((16#${h:4:4})) n3=$((16#${h:8:4})) n4=$((16#${h:12:4}))
  nf=${#POOL_F[@]}; i=$((n1 % nf)); j=$(( (i + 1 + (n1 / nf) % (nf - 1)) % nf ))
  X="feature-${POOL_F[$i]%%:*}"; FX="${POOL_F[$i]#*:}"
  Y="feature-${POOL_F[$j]%%:*}"; FY="${POOL_F[$j]#*:}"
  k=$((n2 % ${#POOL_C[@]})); C="${POOL_C[$k]%%|*}"; M1="${POOL_C[$k]#*|}"
  BC="${POOL_B[$((n3 % ${#POOL_B[@]}))]}"
  k=$((n4 % ${#POOL_L[@]})); LBR="${POOL_L[$k]%%|*}"; FINAL="${POOL_L[$k]#*|}"
  # dans le sujet d'entrainement, le fichier C ne doit pas porter le nom d'un fichier de branche
  [ "$C" = "$FX" ] || [ "$C" = "$FY" ] && { C="note-$C"; }
  return 0
}
