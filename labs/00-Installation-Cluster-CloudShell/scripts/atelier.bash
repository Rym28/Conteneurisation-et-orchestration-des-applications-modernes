# ==============================================================================
# MG918 : commande « atelier » (chargée par usine.env, donc par ~/.bashrc)
#
#   atelier 04      prépare le terminal pour l'Atelier 04, quel que soit le point de départ
#
# Chaque atelier devient indépendant : la commande met à jour le dépôt de la formation,
# clone Padel365 si besoin, range les modifications en cours (git stash), place le dépôt
# sur la branche de départ de l'atelier et recrée ce que l'atelier suppose déjà là
# (machines de la partie 1 pour l'Atelier 02-2, aucune machine d'un essai précédent pour l'Atelier 02-1, Padel365 déployé pour les Ateliers 06-2 et 07,
# cluster libre pour les Ateliers 06-1 et 08). Elle se termine dans ~/padel365.
# C'est une fonction (et non un script) : elle peut définir HOTE et changer de dossier.
# ==============================================================================

atelier() {
  local n="${1:-}" branche=""
  case "$n" in
    01|1)          n=01 ;;
    02|2|02-1|2-1) n=02-1; branche=pratique-iac-depart ;;
    02-2|2-2)      n=02-2; branche=pratique-ansible-depart ;;
    03|3)          n=03;   branche=pratique-3.1-depart ;;
    04|4)          n=04;   branche=pratique-3.1-depart ;;
    05|5|05-1|5-1) n=05-1; branche=main ;;
    05-2|5-2)      n=05-2; branche=pratique-5.1-depart ;;
    06|6|06-1|6-1) n=06-1; branche=main ;;
    06-2|6-2)      n=06-2; branche=main ;;
    07|7)          n=07;   branche=main ;;
    08|8)          n=08;   branche=main ;;
    *) echo "Usage : atelier <numéro>   (01, 02-1, 02-2, 03, 04, 05-1, 05-2, 06-1, 06-2, 07, 08)"; return 1 ;;
  esac
  [ -n "${GITLAB_URL:-}" ] || { echo "GITLAB_URL est vide : fermez puis rouvrez le terminal bootstrap (Atelier 00)."; return 1; }

  echo "==> Atelier $n : préparation"
  # 1. Dépôt de la formation à jour (énoncés, scripts, cette commande)
  git -C ~/formation pull -q --ff-only 2>/dev/null && . ~/formation/labs/00-Installation-Cluster-CloudShell/scripts/atelier.bash

  # 01 : l'atelier commence par le clone ; « atelier 01 » sert seulement à repartir de zéro
  if [ "$n" = 01 ]; then _atelier_01; return; fi

  # 2. Padel365 cloné (Git demande votre identifiant GitLab, puis votre jeton comme mot de passe)
  if [ ! -d ~/padel365/.git ]; then
    git clone -q "$GITLAB_URL/padel365/padel365.git" ~/padel365 || { echo "Clonage impossible : vérifiez votre identifiant et votre jeton."; return 1; }
  fi
  cd ~/padel365 || return 1
  git fetch -q origin --prune || { echo "git fetch impossible : vérifiez votre jeton."; return 1; }

  # 02-2 : machines de la partie 1 présentes et dépôt encore sur sa branche : on garde tout tel quel
  if [ "$n" = 02-2 ] && _atelier_machines_existent && [ -f terraform/main.tf ] \
     && case "$(git branch --show-current)" in pratique-iac-depart|pratique-ansible-depart) true ;; *) false ;; esac; then
    echo "    Machines de la partie 1 trouvées : dépôt laissé tel quel (branche $(git branch --show-current))."
  else
    # 3. Modifications en cours rangées, jamais perdues (git stash list, puis git stash pop).
    #    Jamais les fichiers locaux de Terraform : l'état (*.tfstate) doit rester en place,
    #    sinon Terraform perd la trace des machines de l'Atelier 02 (et .terraform/ pèse 700 Mo).
    local garder=(':(exclude,glob)**/*.tfstate' ':(exclude,glob)**/*.tfstate.*' ':(exclude,glob)**/*.tfplan' \
                  ':(exclude,glob)**/.terraform/**' ':(exclude,glob)**/.terraform.lock.hcl')
    if [ -n "$(git status --porcelain -- . "${garder[@]}")" ]; then
      git stash push -q -u -m "avant atelier $n" -- . "${garder[@]}" && echo "    Vos modifications en cours sont rangées : git stash list"
    fi
    # 4. Branche de départ, alignée sur GitLab
    git switch -q "$branche" 2>/dev/null || git switch -q -c "$branche" "origin/$branche" || return 1
    git merge -q --ff-only "origin/$branche" 2>/dev/null || echo "    La branche $branche contient vos propres commits : elle n'est pas réalignée."
    echo "    Branche : $branche"
  fi

  # 5. Ce que l'atelier suppose déjà en place
  case "$n" in
    04) _atelier_04 ;;
    02-1) _atelier_02_1 || return 1 ;;
    02-2) _atelier_machines || return 1 ;;
    06-1) _atelier_liberer_8080; _atelier_vider_cluster ;;
    06-2) _atelier_liberer_8080; _atelier_padel365 1.4.0 || return 1 ;;
    07) _atelier_hote; _atelier_padel365 1.4.1 || return 1 ;;
    08) _atelier_vider_cluster; _atelier_hote ;;
  esac
  echo "==> Prêt pour l'Atelier $n (dossier : $(pwd))"
}

# Atelier 06-2 : « sonde » appelle l'API par son Service deux fois par seconde et affiche
# le code HTTP de chaque réponse (200 = OK). Ctrl+C l'arrête et supprime son pod.
sonde() {
  kubectl run sonde --rm -it --restart=Never --image=curlimages/curl:8.11.1 -- \
    sh -c 'while true; do curl -s -o /dev/null -w "%{http_code} " http://padel365-api/api/version; sleep 0.5; done'
}

# Ateliers 06-1 et 06-2 : le tunnel du navigateur utilise le port 8080 de bootstrap.
# Un tunnel oublié (Ctrl+C non fait) ou Padel365 encore lancée par Compose (Atelier 04)
# le garderait occupé (« address already in use ») : on les arrête.
_atelier_liberer_8080() {
  pkill -f "kubectl port-forward" 2>/dev/null && echo "    Ancien tunnel kubectl port-forward arrêté."
  if [ -n "$(DB_PASSWORD=x docker compose -f ~/padel365/compose.yaml ps -q 2>/dev/null)" ]; then
    DB_PASSWORD=x docker compose -f ~/padel365/compose.yaml down >/dev/null 2>&1 && echo "    Padel365 de l'Atelier 04 (Compose) arrêtée : le port 8080 est libre."
  fi
}

# Atelier 07 : « mesure » appelle le classement par le nom de domaine (Gateway, port 30080)
# et affiche son temps de réponse en secondes.
mesure() {
  curl -s -o /dev/null -w "classement : %{time_total} s (code %{http_code})\n" "http://$HOTE:30080/api/classement"
}

# Atelier 01 : repartir de zéro. L'ancien dossier ~/padel365 est mis de côté (rien n'est perdu)
# et vos deux branches de l'essai précédent sont supprimées de GitLab.
_atelier_01() {
  local p d w
  read -rp "    Votre prénom, comme dans vos branches (integration-<prenom>) : " p
  [ -n "$p" ] || { echo "    Prénom vide : rien n'est fait."; return 1; }
  w=$(mktemp -d); git -C "$w" init -q
  for b in "integration-$p" "feature/version-$p"; do
    git -C "$w" push -q "$GITLAB_URL/padel365/padel365.git" --delete "$b" 2>/dev/null && echo "    Branche $b supprimée de GitLab."
  done
  rm -rf "$w"
  if [ -d ~/padel365 ]; then
    d=~/padel365-essai-$(date +%Hh%M); mv ~/padel365 "$d" && echo "    Ancien dossier mis de côté : $d"
  fi
  cd ~ || return 1
  echo "==> Prêt pour l'Atelier 01 : reprenez à l'étape 2 (le clone)."
}

# Atelier 04 : repartir de zéro et ouvrir Padel365 au navigateur
_atelier_04() {
  git checkout -q origin/main -- api/Dockerfile api/.dockerignore && echo "    Dockerfile de l'API repris de main (Atelier 03 non requis)."
  # Ce qu'un essai précédent a pu laisser : application Compose, conteneurs, réseau et volume créés à la main
  DB_PASSWORD=x docker compose down -v --remove-orphans >/dev/null 2>&1
  docker rm -f db api essai >/dev/null 2>&1
  docker network rm padel-net >/dev/null 2>&1
  docker volume rm pgdata notes >/dev/null 2>&1
  echo "    Conteneurs, réseau et volumes d'un essai précédent supprimés."
  # Adresse du frontend (le port 8080 de bootstrap est ouvert dès sa création, par launch-bootstrap.sh)
  export ADRESSE_WEB="http://$(curl -s https://checkip.amazonaws.com):8080"
  echo "    Adresse de Padel365 pour votre navigateur (exercice 4) : $ADRESSE_WEB"
}

# Nom de domaine de l'application : padel365.<IP publique de k8s-control, tirets>.sslip.io
_atelier_hote() {
  local ip
  ip=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' | cut -d/ -f3 | cut -d: -f1)
  export HOTE="padel365.${ip//./-}.sslip.io"
  sed -i '/^export HOTE=/d' ~/.bashrc
  echo "export HOTE=$HOTE" >> ~/.bashrc
  echo "    HOTE=$HOTE"
}

# Supprime ce que les Ateliers 06 à 08 ont pu laisser dans le cluster
_atelier_vider_cluster() {
  local ns
  for ns in padel365-dev padel365-prod; do
    helm uninstall padel365 -n "$ns" >/dev/null 2>&1
  done
  ns=$(kubectl get namespaces -o name | grep -E 'namespace/padel365(-dev|-prod)?$' | cut -d/ -f2)
  if [ -n "$ns" ]; then
    echo "    Suppression des namespaces : $ns (une minute au plus)"
    kubectl delete namespace $ns --wait=true >/dev/null
  fi
  kubectl config set-context --current --namespace=default >/dev/null
  echo "    Cluster libre."
}

# Ateliers 06-2 et 07 : Padel365 doit tourner dans le namespace padel365
# (fin de l'Atelier 06-1 pour 06-2 : version 1.4.0 ; fin de l'Atelier 06-2 pour 07 : version 1.4.1)
_atelier_padel365() {
  local version="${1:-1.4.1}"
  # api et web (Deployments) + db (StatefulSet)
  # Essai précédent cassé (jeton faux, ImagePullBackOff) : on repart d'un namespace neuf
  if [ "$(kubectl get deploy,statefulset -n padel365 --no-headers 2>/dev/null | wc -l)" -ge 3 ] \
     && ! kubectl get pods -n padel365 --no-headers 2>/dev/null | grep -qE 'ImagePullBackOff|ErrImagePull'; then
    kubectl config set-context --current --namespace=padel365 >/dev/null
    echo "    Padel365 tourne déjà dans le namespace padel365 : remis dans l'état de départ."
    _atelier_remettre "$version"
    return 0
  fi
  echo "    Padel365 n'est pas déployé : déploiement de la version $version (2 à 3 minutes)."
  kubectl delete namespace padel365 --ignore-not-found --wait=true >/dev/null
  kubectl create namespace padel365 >/dev/null
  kubectl config set-context --current --namespace=padel365 >/dev/null
  # Identifiants du registre : ceux de « docker login » s'il a été fait (Ateliers 03 à 05), sinon demandés
  if grep -q "$REGISTRE" ~/.docker/config.json 2>/dev/null && ! grep -q '"credsStore"' ~/.docker/config.json; then
    kubectl create secret generic gitlab-registry --type=kubernetes.io/dockerconfigjson \
      --from-file=.dockerconfigjson="$HOME/.docker/config.json" >/dev/null
    echo "    Identifiants du registre repris de votre docker login."
  else
    local ident jeton
    read -rp  "    Votre identifiant GitLab : " ident
    read -rsp "    Votre jeton GitLab (rien ne s'affiche) : " jeton; echo
    kubectl create secret docker-registry gitlab-registry --docker-server="$REGISTRE" \
      --docker-username="$ident" \
      --docker-password="$jeton" >/dev/null
  fi
  kubectl patch serviceaccount default -p '{"imagePullSecrets": [{"name": "gitlab-registry"}]}' >/dev/null
  sed -s -e "1i ---" -e "s#registry.usine.local#$REGISTRE#; s#api:1.4.0#api:$version#" ~/padel365/k8s/*.yaml | kubectl apply -f - >/dev/null
  kubectl rollout status deploy/padel365-api --timeout=5m >/dev/null && echo "    Padel365 $version déployé." \
    || { echo "    L'API ne démarre pas (jeton incorrect ? ErrImagePull) : faites docker login \$REGISTRE, puis relancez la même commande atelier."; return 1; }
}

# Ateliers 06-2 et 07 : Padel365 déjà déployé, mais peut-être modifié par un essai précédent
# (06-2 : autre version, répliques, sonde ; 07 : NodePort, Gateway, ConfigMap, NetworkPolicy).
# On remet l'état de départ de l'atelier sans redéployer (quelques secondes, aucun jeton demandé).
_atelier_remettre() {
  local version="$1" k="kubectl -n padel365"
  $k delete pod sonde dns intrus --ignore-not-found --grace-period=1 >/dev/null 2>&1   # attend la fin : « sonde » peut être relancée aussitôt
  $k delete networkpolicy --all >/dev/null 2>&1
  $k delete httproute,gateway --all >/dev/null 2>&1
  $k set env deploy/padel365-api PADEL365_DEMO_LATENCECLASSEMENTMS- >/dev/null 2>&1
  $k delete configmap padel365-api-config --ignore-not-found >/dev/null 2>&1
  if [ "$($k get svc padel365-web -o jsonpath='{.spec.type}' 2>/dev/null)" = NodePort ]; then
    $k patch svc padel365-web --type json \
      -p '[{"op":"replace","path":"/spec/type","value":"ClusterIP"},{"op":"remove","path":"/spec/ports/0/nodePort"}]' >/dev/null
  fi
  $k set image deploy/padel365-api api="$REGISTRE/padel365/padel365/api:$version" >/dev/null
  $k set image deploy/padel365-web web="$REGISTRE/padel365/padel365/web:1.4.0" >/dev/null
  $k scale deploy/padel365-api --replicas=2 >/dev/null
  $k scale deploy/padel365-web --replicas=1 >/dev/null
  $k rollout status deploy/padel365-api --timeout=5m >/dev/null && $k rollout status deploy/padel365-web --timeout=3m >/dev/null \
    && echo "    API $version (2 répliques), frontend 1.4.0, sans NodePort, Gateway, ConfigMap ni NetworkPolicy." \
    || echo "    L'API ne redémarre pas : relancez atelier, ou kubectl delete namespace padel365 puis atelier."
}

# Ateliers 02-1 et 02-2 : une paire de clés « padel365-dev » laissée chez AWS par un essai dont l'état
# Terraform est perdu bloquerait la création (InvalidKeyPair.Duplicate). On la retire seulement si
# Terraform ne la connaît pas et qu'aucune machine ne l'utilise.
_atelier_cle_orpheline() {
  local cle=padel365-dev
  aws ec2 describe-key-pairs --region us-east-1 --key-names "$cle" >/dev/null 2>&1 || return 0
  terraform -chdir=$HOME/padel365/terraform state list 2>/dev/null | grep -q '^aws_key_pair\.' && return 0
  [ -z "$(aws ec2 describe-instances --region us-east-1 --filters "Name=key-name,Values=$cle" \
      "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'Reservations[].Instances[].InstanceId' --output text)" ] || return 0
  aws ec2 delete-key-pair --region us-east-1 --key-name "$cle" >/dev/null && echo "    Paire de clés $cle d'un essai précédent retirée d'AWS."
}

# Atelier 02-1 : un essai précédent a laissé des machines ? On propose de les supprimer pour repartir de zéro
# (sinon le plan de l'exercice 3 afficherait « No changes » au lieu de « 9 to add »).
_atelier_02_1() {
  _atelier_machines_existent || { _atelier_cle_orpheline; return 0; }
  local r
  read -rp "    Des machines d'un essai précédent existent. Les supprimer pour repartir de zéro ? (o/N) " r
  case "$r" in o|O|oui) ;; *) echo "    Machines gardées."; return 0 ;; esac
  export TF_VAR_cle_ssh_publique="$(cat ~/.ssh/padel365.pub 2>/dev/null)"
  export TF_VAR_cidr_admin="$(curl -s https://checkip.amazonaws.com)/32"
  # Vos fichiers viennent d'être rangés (git stash) : on détruit avec le code complet de la solution
  # (branche pratique-ansible-depart) et votre état Terraform, sans toucher à vos fichiers.
  local w; w=$(mktemp -d)
  git archive origin/pratique-ansible-depart terraform | tar -x -C "$w" || return 1
  cp terraform/.terraform.lock.hcl "$w/terraform/" 2>/dev/null
  echo "    Suppression des machines (2 minutes)."
  if TF_DATA_DIR="$HOME/padel365/terraform/.terraform" terraform -chdir="$w/terraform" destroy -auto-approve -input=false \
       -var-file=formation.tfvars -state="$HOME/padel365/terraform/terraform.tfstate" >/dev/null; then
    echo "    Machines supprimées."; rm -rf "$w"
  else
    echo "    Suppression impossible : demandez au formateur (dossier gardé : $w)."; return 1
  fi
}

# Atelier 02-2 : les machines de la partie 1 existent-elles (état Terraform avec des adresses) ?
_atelier_machines_existent() {
  [ -f ~/padel365/terraform/terraform.tfstate ] && terraform -chdir=$HOME/padel365/terraform output ips 2>/dev/null | grep -q '[0-9]\.'
}

# Atelier 02-2 : valeurs personnelles de Terraform (exercices 4 et 5), puis machines créées si besoin
_atelier_machines() {
  [ -f ~/.ssh/padel365 ] || ssh-keygen -q -t ed25519 -f ~/.ssh/padel365 -N "" -C "padel365"
  export TF_VAR_cle_ssh_publique="$(cat ~/.ssh/padel365.pub)"
  export TF_VAR_cidr_admin="$(curl -s https://checkip.amazonaws.com)/32"
  if _atelier_machines_existent; then
    terraform -chdir=terraform output ips; return 0
  fi
  echo "    Partie 1 non faite : création des deux machines avec la solution Terraform (2 minutes)."
  terraform -chdir=terraform init -input=false >/dev/null || return 1
  _atelier_cle_orpheline
  terraform -chdir=terraform apply -auto-approve -input=false -var-file=formation.tfvars >/dev/null || return 1
  terraform -chdir=terraform output ips
}
