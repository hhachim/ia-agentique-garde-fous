#!/usr/bin/env bash
# Appelé par Copilot avant chaque outil. Reçoit l'appel en JSON sur son entrée, répond en JSON sur sa sortie :
#   {"permissionDecision": "deny", "permissionDecisionReason": "…"}   pour refuser
#   rien du tout                                                     pour laisser le réglage normal décider
set -euo pipefail

appel=$(cat)
outil=$(jq -r .toolName <<< "$appel")
commande=$(jq -r '.toolArgs | (if type == "string" then (fromjson? // {}) else . end) | .command // ""' <<< "$appel")

# À écrire : refuser sudo, rm -rf, et tout téléchargement envoyé à un shell.
[[ $outil == bash ]] || exit 0

refuser() {
  jq -cn --arg r "$1" '{permissionDecision: "deny", permissionDecisionReason: $r}'
  exit 0
}

# Un mot entier : « pseudonyme » ne doit pas être pris pour « sudo ».
avant='(^|[^[:alnum:]_-])'
apres='($|[^[:alnum:]_-])'

if [[ $commande =~ ${avant}sudo${apres} ]]; then refuser "sudo est interdit"; fi

# rm avec récursif ET forcé, dans n'importe quel ordre, options courtes ou longues.
while IFS= read -r morceau; do
  [[ $morceau =~ ${avant}rm[[:space:]] ]] || continue
  if [[ $morceau =~ [[:space:]](-[[:alpha:]]*[rR]|--recursive) && $morceau =~ [[:space:]](-[[:alpha:]]*f|--force) ]]; then
    refuser "suppression récursive forcée interdite"
  fi
done < <(tr ';&|' '\n\n\n' <<< "$commande")

if [[ $commande =~ (curl|wget)[^\;]*\|[[:space:]]*(sudo[[:space:]]+)?([^[:space:]]*/)?(ba|z|da|k)?sh${apres} ]]; then
  refuser "téléchargement envoyé à un shell"
fi
