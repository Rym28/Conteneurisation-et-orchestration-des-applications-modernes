#!/usr/bin/env bash
# ==============================================================================
# Prépare GitLab pour la session : jeton root, groupe et projet padel365/padel365,
# un compte Developer par stagiaire, protection de main et des branches pratique-*.
# À lancer SUR usine-gitlab (ssh -i labsuser.pem ubuntu@<IP>), une fois GitLab démarré :
#   bash preparer-gitlab.sh stagiaires.txt
# stagiaires.txt : une ligne par stagiaire « identifiant;Prénom Nom;email »
#   lea;Léa Martin;lea.martin@exemple.fr
# Sortie : comptes-gitlab.csv (identifiant;mot de passe initial) à distribuer, puis à supprimer.
# Relançable : ce qui existe déjà est conservé.
# ==============================================================================
set -euo pipefail
LISTE="${1:?usage : bash preparer-gitlab.sh stagiaires.txt}"
source /opt/usine/.env
API="https://${GITLAB_HOST}/api/v4"
CONTENEUR="$(docker compose -f /opt/usine/compose.yaml ps -q gitlab)"
JETON_FICHIER=/opt/usine/.jeton-root
json() { python3 -c "import sys,json;d=json.load(sys.stdin);print($1)"; }

# 1. Jeton root (portée api), créé une fois et gardé dans /opt/usine/.jeton-root (600)
if [ ! -s "$JETON_FICHIER" ]; then
  JETON="glpat-$(openssl rand -hex 16)"
  sudo docker exec "$CONTENEUR" gitlab-rails runner "
    t = User.find_by_username('root').personal_access_tokens.create!(name: 'preparation-formation',
          scopes: [:api], expires_at: 30.days.from_now)
    t.set_token('${JETON}'); t.save!" >/dev/null
  echo "$JETON" | sudo tee "$JETON_FICHIER" >/dev/null && sudo chmod 600 "$JETON_FICHIER"
fi
ROOT="PRIVATE-TOKEN: $(sudo cat "$JETON_FICHIER")"
appel() { curl -sf -H "$ROOT" -H "Content-Type: application/json; charset=utf-8" "$@"; }

# 2. Inscriptions fermées : seuls les comptes créés ici existent
appel -X PUT "$API/application/settings" -d '{"signup_enabled": false}' >/dev/null

# 3. Groupe et projet
GID=$(appel "$API/groups?search=padel365" | json "next((g['id'] for g in d if g['path']=='padel365'), '')")
[ -n "$GID" ] || GID=$(appel -X POST "$API/groups" -d '{"name":"padel365","path":"padel365","visibility":"internal"}' | json "d['id']")
PID=$(appel "$API/projects/padel365%2Fpadel365" 2>/dev/null | json "d['id']" || true)
[ -n "$PID" ] || PID=$(appel -X POST "$API/projects" -d "{\"name\":\"padel365\",\"path\":\"padel365\",\"namespace_id\":$GID,\"visibility\":\"internal\"}" | json "d['id']")
echo "Projet padel365/padel365 : id $PID"

# 4. Comptes stagiaires (Developer sur le projet)
: > comptes-gitlab.csv
chmod 600 comptes-gitlab.csv
while IFS=';' read -r login nom email; do
  [ -z "${login// }" ] && continue
  UID_=$(appel "$API/users?username=$login" | json "d[0]['id'] if d else ''")
  if [ -z "$UID_" ]; then
    MDP="Pad-$(openssl rand -hex 6)-365"
    python3 -c "import json,sys;print(json.dumps({'username':sys.argv[1],'name':sys.argv[2],'email':sys.argv[3],'password':sys.argv[4],'skip_confirmation':True}))" \
      "$login" "$nom" "$email" "$MDP" > /tmp/utilisateur.json
    UID_=$(appel -X POST "$API/users" --data-binary @/tmp/utilisateur.json | json "d['id']")
    rm -f /tmp/utilisateur.json
    echo "$login;$MDP" >> comptes-gitlab.csv
  fi
  appel -X POST "$API/projects/$PID/members" -d "{\"user_id\":$UID_,\"access_level\":30}" >/dev/null 2>&1 || true
  echo "  $login : Developer"
done < "$LISTE"

# 5. Protection : personne ne pousse, seuls les Maintainers fusionnent
#    (GitLab ne protège main que partiellement par défaut, et pas les branches pratique-*)
for b in main 'pratique-*'; do
  enc=$(python3 -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1],safe=''))" "$b")
  curl -s -o /dev/null -H "$ROOT" -X DELETE "$API/projects/$PID/protected_branches/$enc" || true
  appel -X POST "$API/projects/$PID/protected_branches" -d "{\"name\":\"$b\",\"push_access_level\":0,\"merge_access_level\":40}" >/dev/null
  echo "Branche protégée : $b (push : personne, fusion : Maintainers)"
done

echo ""
echo "Terminé. Poussez le dépôt Padel365 et ses branches pratique-*-depart (voir la fiche),"
echo "distribuez comptes-gitlab.csv, puis supprimez-le."
