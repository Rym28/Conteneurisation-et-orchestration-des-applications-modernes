#!/usr/bin/env bash
# ==============================================================================
# Pilote l'usine partagée (formateur, MG918) : usine-gitlab (GitLab + registre)
# et usine-ci (GitLab Runner, qui exécute les pipelines GitLab CI de l'Atelier 05).
# À lancer dans AWS CloudShell, dans le Learner Lab du FORMATEUR.
#   bash usine.sh demarrer   démarre les 2 instances, attend GitLab et le registre,
#                            puis vérifie le GitLab Runner et l'installe s'il manque
#   bash usine.sh runner     vérifie le runner et l'installe s'il manque (usine déjà démarrée)
#   bash usine.sh arreter    arrête les 2 instances (données et adresses conservées)
#   bash usine.sh etat       état des instances et des services
# Les adresses IP sont fixes (Elastic IP) : elles survivent aux arrêts.
# Le runner a besoin de la clé SSH du Learner Lab : labsuser.pem dans le dossier courant
# (AWS Details > Download PEM), ou son chemin dans CLE=… . Sans elle, il est seulement signalé.
# Une usine NEUVE n'a pas de runner : « demarrer » l'enregistre et le lance une fois ; il
# survit ensuite aux arrêts (configuration dans /srv/gitlab-runner sur usine-ci).
# ==============================================================================
set -euo pipefail
export AWS_DEFAULT_REGION="${USINE_REGION:-us-east-1}" AWS_PAGER=""
FILTRE="Name=tag:Name,Values=usine-gitlab,usine-ci"

instances() { # $1 : états recherchés
  aws ec2 describe-instances --filters "$FILTRE" "Name=instance-state-name,Values=$1" \
    --query 'Reservations[].Instances[].InstanceId' --output text | tr -d '\r'
}
ip_fixe() {
  aws ec2 describe-addresses --filters "Name=tag:Name,Values=$1" \
    --query 'Addresses[0].PublicIp' --output text | tr -d '\r'
}
adresses() {
  local g c
  g=$(ip_fixe usine-gitlab) c=$(ip_fixe usine-ci)
  IP_GITLAB=$g IP_CI=$c
  if [ "$g" = None ] || [ "$c" = None ]; then
    echo "Adresses fixes introuvables : l'usine n'existe pas dans ce compte." >&2; exit 1
  fi
  g=${g//./-} c=${c//./-}
  # Jenkins et SonarQube (formation MG7080) ne sont pas vérifiés : MG918 n'attend que GitLab et le registre
  URLS=("https://gitlab.$g.sslip.io/users/sign_in" "https://registry.$g.sslip.io/v2/")
}
services() { # renvoie 0 si GitLab et le registre répondent
  local u code ok=0
  for u in "${URLS[@]}"; do
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 8 "$u" || true)
    echo "  $code  $u"
    if [ "$code" = 200 ] || [ "$code" = 401 ]; then ok=$((ok + 1)); fi
  done
  [ "$ok" -eq "${#URLS[@]}" ]
}

RUNNER_IMAGE="gitlab/gitlab-runner:v19.5.0"   # aligner sur la version de GitLab (19.5.x)
CLE="${CLE:-labsuser.pem}"

cache_trivy() { # base de vulnérabilités Trivy partagée par les jobs : scan en ~5 s au lieu de ~70 s
  # Le dossier /srv/trivy-cache de usine-ci est monté dans chaque job (cache par défaut de l'image Trivy),
  # puis les bases sont téléchargées une fois ici, avant que 12 pipelines ne la réclament en même temps.
  ssh "${ssh_opts[@]}" ubuntu@"$IP_CI" "sudo grep -q trivy-cache /srv/gitlab-runner/config/config.toml || \
      sudo sed -i 's#\"/cache\"\]#\"/cache\", \"/srv/trivy-cache:/root/.cache/trivy\"]#' /srv/gitlab-runner/config/config.toml; \
    sudo mkdir -p /srv/trivy-cache && \
    sudo docker run --rm -v /srv/trivy-cache:/root/.cache/trivy aquasec/trivy:0.76.2 image --download-db-only -q && \
    sudo docker run --rm -v /srv/trivy-cache:/root/.cache/trivy aquasec/trivy:0.76.2 image --download-java-db-only -q" \
    && echo "  Runner : bases Trivy (vulnérabilités + Java, ~1 Go) à jour dans le cache partagé." \
    || echo "  Runner : base Trivy non téléchargée (les scans la téléchargeront eux-mêmes)." >&2
}

runner() { # vérifie le GitLab Runner d'instance et l'installe s'il manque (idempotent)
  if [ ! -f "$CLE" ]; then
    echo "  Runner : non vérifié ($CLE introuvable). Téléversez labsuser.pem (AWS Details > Download PEM),"
    echo "           puis relancez : bash usine.sh runner"
    return 0
  fi
  chmod 600 "$CLE"
  local ssh_opts=(-i "$CLE" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10)
  local gitlab_url="https://gitlab.${IP_GITLAB//./-}.sslip.io" en_ligne jeton
  # Le port 22 de l'usine n'est ouvert qu'à l'adresse du formateur (cidr_admin) : sans SSH, on ne touche à rien
  if ! ssh "${ssh_opts[@]}" ubuntu@"$IP_GITLAB" true 2>/dev/null; then
    echo "  Runner : non vérifié (SSH refusé depuis l'adresse $(curl -s --max-time 5 https://checkip.amazonaws.com || echo inconnue))."
    echo "           Le runner redémarre seul avec usine-ci. Pour le vérifier, autorisez cette adresse sur le port 22"
    echo "           (console EC2, groupe de sécurité usine-mg7080), puis : bash usine.sh runner"
    return 0
  fi
  # Runners en ligne, vus par l'API de GitLab (jeton root déposé sur usine-gitlab à sa création)
  en_ligne=$(ssh "${ssh_opts[@]}" ubuntu@"$IP_GITLAB" \
    "curl -sk -H \"PRIVATE-TOKEN: \$(sudo cat /opt/usine/.jeton-root)\" '$gitlab_url/api/v4/runners/all?status=online' \
     | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))'" 2>/dev/null || echo "?")
  if [ "$en_ligne" != "?" ] && [ "$en_ligne" -ge 1 ]; then
    echo "  Runner : $en_ligne en ligne (Admin > CI/CD > Runners)."
    [ "${1:-}" = verifier ] || cache_trivy
    return 0
  fi
  if [ "${1:-}" = verifier ]; then
    echo "  Runner : aucun en ligne. Pour l'installer : bash usine.sh runner"; return 0
  fi
  echo "  Runner : aucun en ligne. Installation sur usine-ci (2 à 4 minutes)…"
  # Usine neuve : on enregistre un runner d'instance ; usine existante : on relance le conteneur
  if ! ssh "${ssh_opts[@]}" ubuntu@"$IP_CI" 'sudo test -f /srv/gitlab-runner/config/config.toml'; then
    jeton=$(ssh "${ssh_opts[@]}" ubuntu@"$IP_GITLAB" \
      "curl -sfk -H \"PRIVATE-TOKEN: \$(sudo cat /opt/usine/.jeton-root)\" -X POST '$gitlab_url/api/v4/user/runners' \
         --data runner_type=instance_type --data run_untagged=true --data description=runner-mg918 \
       | python3 -c 'import json,sys; print(json.load(sys.stdin)[\"token\"])'") \
      || { echo "  Runner : création refusée par GitLab (jeton root ?)." >&2; return 1; }
    ssh "${ssh_opts[@]}" ubuntu@"$IP_CI" "sudo mkdir -p /srv/gitlab-runner/config && \
      sudo docker run --rm -v /srv/gitlab-runner/config:/etc/gitlab-runner $RUNNER_IMAGE register --non-interactive \
        --url '$gitlab_url' --token '$jeton' --executor docker --description runner-mg918 \
        --docker-image docker:27-cli \
        --docker-volumes /var/run/docker.sock:/var/run/docker.sock --docker-volumes /cache >/dev/null && \
      sudo sed -i 's/^concurrent = .*/concurrent = 4/' /srv/gitlab-runner/config/config.toml"
  fi
  ssh "${ssh_opts[@]}" ubuntu@"$IP_CI" "sudo docker rm -f gitlab-runner >/dev/null 2>&1; \
    sudo docker run -d --name gitlab-runner --restart always \
      -v /srv/gitlab-runner/config:/etc/gitlab-runner -v /var/run/docker.sock:/var/run/docker.sock $RUNNER_IMAGE >/dev/null && \
    sudo docker exec gitlab-runner gitlab-runner verify 2>&1 | grep -q 'is valid' && \
    for i in maven:3.9-eclipse-temurin-21 eclipse-temurin:21-jre-alpine docker:27-cli aquasec/trivy:0.76.2; do sudo docker pull -q \$i >/dev/null; done" \
    && echo "  Runner : runner-mg918 installé et valide (images des ateliers pré-téléchargées)." \
    || { echo "  Runner : échec de l'installation sur usine-ci." >&2; return 1; }
  cache_trivy
}

if ! aws sts get-caller-identity >/dev/null 2>&1; then
  echo "AWS refuse les identifiants : relancez Start Lab, puis rouvrez CloudShell." >&2; exit 1
fi
adresses
case "${1:-}" in
  demarrer)
    ids=$(instances stopping)
    if [ -n "$ids" ]; then echo "Arrêt en cours, attente…"; aws ec2 wait instance-stopped --instance-ids $ids; fi
    ids=$(instances stopped)
    if [ -n "$ids" ]; then aws ec2 start-instances --instance-ids $ids >/dev/null; fi
    ids=$(instances pending,running)
    if [ "$(wc -w <<<"$ids")" -ne 2 ]; then echo "Il manque une instance de l'usine." >&2; exit 1; fi
    aws ec2 wait instance-running --instance-ids $ids
    echo "Instances démarrées, attente des services…"
    for _ in $(seq 1 60); do
      if resultat=$(services); then echo "$resultat"; runner; echo "==> Usine prête."; exit 0; fi
      sleep 10
    done
    echo "$resultat"; echo "Un service ne répond pas : voir « Dépannage »." >&2; exit 1 ;;
  runner)
    if services; then runner; else echo "GitLab ne répond pas : bash usine.sh demarrer" >&2; exit 1; fi ;;
  arreter)
    ids=$(instances pending,running)
    if [ -z "$ids" ]; then echo "L'usine est déjà arrêtée."; exit 0; fi
    aws ec2 stop-instances --instance-ids $ids >/dev/null
    aws ec2 wait instance-stopped --instance-ids $ids
    echo "==> Usine arrêtée (données et adresses conservées)." ;;
  etat)
    aws ec2 describe-instances --filters "$FILTRE" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
      --query 'Reservations[].Instances[].[Tags[?Key==`Name`]|[0].Value,State.Name,PublicIpAddress]' --output text
    if services; then runner verifier; echo "==> Usine prête."; else echo "==> Usine indisponible."; fi ;;
  *) echo "usage : bash usine.sh demarrer|runner|arreter|etat" >&2; exit 2 ;;
esac
