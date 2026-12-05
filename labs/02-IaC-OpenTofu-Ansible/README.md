# Atelier 02 : Infrastructure as Code, puis conteneur contre VM

### Objectifs Pédagogiques :
* **Lire** une infrastructure décrite en code : fournisseur, module, ressources, variables, étiquettes de coûts.
* **Prévoir** avec `tofu plan` ce qui va être créé, **avant** d'agir, puis **créer** l'environnement de recette de Padel365 sur AWS.
* **Configurer** les machines créées avec Ansible et **prouver l'idempotence** : une seconde exécution ne change rien.
* **Détecter** une dérive (modification manuelle) et **détruire** l'environnement sans rien oublier.
* **Mesurer** ce qu'un conteneur change par rapport aux VM que vous venez de créer : taille, temps de démarrage, noyau partagé.
* **Montrer** qu'un conteneur n'est qu'un **processus isolé** de l'hôte : espaces de noms (*namespaces*) et limites de ressources (*cgroups*).

> Programme MG918 : chapitre 1 « Concepts introductifs » (Infrastructure as Code et gestion de configuration : Terraform / OpenTofu, Ansible ; conteneurs vs machines virtuelles) · Objectif « Comprendre les principes fondamentaux de la conteneurisation »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). OpenTofu, Ansible et l'AWS CLI sont installés sur `bootstrap`, qui agit dans **votre** Learner Lab grâce à son rôle IAM : aucun identifiant AWS à copier.
* **Branche :** `main`. Le code OpenTofu (`infra/`) et le playbook Ansible (`ansible/`) sont complets : vous les **lisez** et les **exécutez**, vous n'écrivez qu'un fichier de clé.
* **Coût :** l'atelier crée deux petites machines `t3.small` pendant une vingtaine de minutes. L'exercice 6 les supprime : ne le sautez pas.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**.

</div>

---

## Contexte Métier

À l'Atelier 01, Padel365 s'est révélée prête pour le cloud : sans état, configurée par l'environnement, donc multipliable comme du *cattle*. Reste l'infrastructure : la recette a été installée à la main il y a deux ans, personne ne sait plus exactement comment, et elle ne ressemble plus à la production. Quand un serveur tombe, on le « soigne » pendant des heures : c'est un animal de compagnie (*pet*).

L'équipe veut traiter ses machines comme du **bétail** (*cattle*) : identiques, numérotées, recréées depuis le code en quelques minutes. Deux outils complémentaires :

| Outil | Rôle | Principe |
| :--- | :--- | :--- |
| **OpenTofu** (fork open source de Terraform) | **Créer** le réseau et les machines | Déclaratif, avec un **état** : il ne change que l'écart entre le code et la réalité |
| **Ansible** | **Configurer** les machines existantes : paquets, comptes, SSH, Docker | Idempotent : relancé, il ne refait rien |

Une fois ces VM créées et chronométrées, vous les comparerez à un **conteneur** : c'est la question qui ouvre le chapitre suivant du programme.

```text
infra/  (OpenTofu)                                   ansible/socle.yml
VPC + sous-réseau + passerelle + pare-feu   ──►   2 machines Ubuntu   ──►   paquets, comptes, SSH durci, Docker
étiquettes projet / centre_cout                   padel365-dev-1, -2
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, puis `Ctrl+O` et `Entrée` pour enregistrer, `Ctrl+X` pour quitter.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, mettez Padel365 à jour sur `main` et placez-vous dans le code OpenTofu.

**AWS CloudShell**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`**

```bash
# Clone Padel365, sauf si c'est déjà fait
[ -d ~/padel365 ] || git clone "$GITLAB_URL/padel365/padel365.git" ~/padel365
# Met de côté d'éventuels restes d'un atelier précédent, puis revient sur main à jour
cd ~/padel365 && git stash -u -q; git switch main && git pull -q
# Se place dans le code OpenTofu
cd ~/padel365/infra
# Liste les fichiers et le module réseau
ls; ls modules/vpc
```


<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

L'état d'OpenTofu est chiffré par **votre** phrase de passe : un essai précédent laissé en place empêche de recommencer avec une autre. Vérifiez d'abord qu'aucune machine de recette ne tourne encore.

**Terminal `bootstrap`**

```bash
# Machines de recette encore présentes (aucune ligne = aucune)
aws ec2 describe-instances --filters Name=tag:projet,Values=padel365 Name=instance-state-name,Values=running,stopped --query "Reservations[].Instances[].Tags[?Key=='Name']|[].Value" --output text
```

* **Des machines apparaissent :** détruisez-les d'abord avec la phrase de passe de l'essai précédent (exercice 6).
* **Aucune machine :** effacez l'état et le plan de l'essai précédent, puis reprenez l'exercice 1 :

```bash
# Efface l'état, sa sauvegarde et le plan de l'essai précédent
cd ~/padel365/infra && rm -f terraform.tfstate terraform.tfstate.backup plan.tfplan
```

</details>

---

## Exercice 1 : Lire l'infrastructure

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Le code décrit un **état voulu**, pas une suite de commandes : « je veux 2 machines », pas « crée une machine, puis une autre ».
* Les **variables** séparent ce qui change d'un environnement à l'autre (fichiers `*.tfvars`) de ce qui ne change pas (le code).

</div>

**À faire :** lisez les fichiers dans cet ordre, puis répondez aux questions.

**Terminal `bootstrap`**

```bash
# Version d'OpenTofu, fournisseur AWS, emplacement et chiffrement de l'état
cat versions.tf
# Fournisseur, étiquettes communes, module réseau, image, clé SSH et machines
cat main.tf
# Les paramètres attendus, et leurs valeurs par défaut
cat variables.tf
# Les valeurs de l'environnement de la formation (versionnées, sans secret)
cat formation.tfvars
# Ce que crée le module réseau
grep -n "^resource" modules/vpc/main.tf
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de machines seront créées ? Quelle ligne de `main.tf` le décide, et quelle valeur de `formation.tfvars` ?
2. Aucune ressource ne porte l'étiquette `centre_cout` dans son bloc. Pourquoi toutes l'auront-elles quand même ? À quoi sert cette étiquette pour la DSI ?
3. Pourquoi l'identifiant de l'image Ubuntu n'est-il pas écrit en dur ? Que fait le bloc `data "aws_ami"` ?
4. Trois variables n'ont pas de valeur dans `formation.tfvars` : lesquelles, et pourquoi ne doivent-elles pas être versionnées ?

</div>

---

## Exercice 2 : Planifier, puis créer

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `plan` **montre** sans rien changer ; `apply` **agit**, et enregistre ce qu'il a créé dans l'**état**.
* L'état contient des informations sensibles : ici, OpenTofu le **chiffre**.

</div>

### Étape 1 : Fournir les valeurs personnelles

**À faire :** créez une clé SSH dédiée aux machines, puis fournissez les trois valeurs qui ne vont pas dans Git. Notez votre passphrase.

**Terminal `bootstrap`**

```bash
# Crée une paire de clés dédiée aux machines de recette (sans phrase de passe)
[ -f ~/.ssh/padel365 ] || ssh-keygen -t ed25519 -f ~/.ssh/padel365 -N "" -C "padel365-<prenom>"
# Clé publique déposée sur les machines
export TF_VAR_cle_ssh_publique="$(cat ~/.ssh/padel365.pub)"
# Seule adresse autorisée en SSH : l'adresse publique de bootstrap
export TF_VAR_cidr_admin="$(curl -s https://checkip.amazonaws.com)/32"
# Passphrase de chiffrement de l'état, 16 caractères au moins, saisie masquée
read -rsp "Passphrase (16 caractères min.) : " TF_VAR_passphrase_etat; echo; export TF_VAR_passphrase_etat
# Garde l'état sur bootstrap au lieu d'un GitLab partagé (atelier uniquement)
printf 'terraform {\n  backend "local" {}\n}\n' > backend_override.tf
```

*Si vous ouvrez un nouveau terminal, refaites `cd ~/padel365/infra` et les trois `export`.*

### Étape 2 : Initialiser et planifier

**À faire :** initialisez le dossier (téléchargement du fournisseur AWS), vérifiez la configuration, puis calculez le plan avec les valeurs de la formation.

**Terminal `bootstrap`**

```bash
# Télécharge le fournisseur AWS et prépare l'état local
tofu init
# Vérifie la syntaxe et la cohérence, sans contacter AWS
tofu validate
# Calcule ce qui va être créé, et l'enregistre dans plan.tfplan
tofu plan -var-file=formation.tfvars -out=plan.tfplan
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de ressources le plan va-t-il créer ? Combien viennent du module réseau ?
2. Pourquoi l'adresse IP publique des machines est-elle `(known after apply)` ?
3. Essayez `tofu plan -var-file=formation.tfvars -var env=test`. Que se passe-t-il, et **avant** quel appel à AWS ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

`Success! The configuration is valid.`, puis `Plan: 9 to add, 0 to change, 0 to destroy.` : 6 ressources du module (VPC, sous-réseau, passerelle, table de routage, association, groupe de sécurité), la paire de clés et les 2 machines. Avec `-var env=test`, la règle `validation` de `variables.tf` refuse la valeur **sans contacter AWS**.

</details>

### Étape 3 : Appliquer le plan

**À faire :** appliquez **ce** plan, affichez les adresses des machines, puis vérifiez leurs étiquettes dans AWS.

**Terminal `bootstrap`**

```bash
# Applique exactement le plan enregistré (pas de nouvelle question)
tofu apply plan.tfplan
# Affiche la sortie « ips » : les adresses publiques des machines
tofu output ips
# Nom et centre de coût de vos machines, vus par AWS
aws ec2 describe-instances --filters Name=tag:projet,Values=padel365 Name=instance-state-name,Values=running \
  --query "Reservations[].Instances[].{Nom:Tags[?Key=='Name']|[0].Value,CentreCout:Tags[?Key=='centre_cout']|[0].Value}" --output table
# Ce que contient le fichier d'état : il est chiffré
head -c 300 terraform.tfstate; echo
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de temps la création a-t-elle pris ? Combien en aurait pris une demande de deux serveurs dans votre organisation ?
2. Pourquoi l'état est-il chiffré ? En équipe, où le rangerait-on pour que deux personnes ne l'écrasent pas en même temps ?

</div>

---

## Exercice 3 : Configurer avec Ansible

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* OpenTofu **crée**, Ansible **configure** : les deux outils se passent la main par la sortie `ips`.
* Un playbook décrit un état voulu : relancé, il ne change rien (`changed=0`).

</div>

### Étape 1 : Inventaire et clé d'administrateur

**À faire :** produisez l'inventaire Ansible à partir de la sortie OpenTofu, déposez votre clé publique d'administrateur, puis testez la connexion aux deux machines.

**Terminal `bootstrap`**

```bash
# Se place dans le dossier Ansible
cd ~/padel365/ansible
# Écrit l'inventaire : un groupe « nodes » et les adresses données par OpenTofu
{ echo "[nodes]"; tofu -chdir=../infra output -json ips | jq -r '.[]'; } > inventaire
# Votre clé publique d'administrateur, à votre prénom (jamais de clé privée ici)
cp ~/.ssh/padel365.pub cles/<prenom>.pub
# Clé privée utilisée par Ansible pour se connecter
export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/padel365
# Vérifie qu'Ansible joint les deux machines
ansible nodes -m ping
```

Si `ping` échoue avec `UNREACHABLE`, attendez une minute : les machines finissent de démarrer.

### Étape 2 : Appliquer le socle, deux fois

**À faire :** lisez le playbook, appliquez-le avec **votre** prénom comme seul administrateur, puis relancez exactement la même commande.

**Terminal `bootstrap`**

```bash
# Les tâches du socle : paquets, fuseau horaire, comptes, SSH durci, Docker
grep -n "name:" socle.yml
# Applique le socle, avec votre compte comme seul administrateur
ansible-playbook socle.yml -e '{"admin_users": ["<prenom>"]}'
```

<details class="tip" markdown>
<summary><strong>Indice : une erreur de verrou apt</strong></summary>

Au premier démarrage, Ubuntu installe ses mises à jour en tâche de fond. Le playbook attend le verrou jusqu'à 5 minutes (`lock_timeout: 300`) ; s'il échoue malgré tout, relancez simplement la commande : c'est l'intérêt de l'idempotence.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Que valent `ok`, `changed` et `failed` dans le récapitulatif (`PLAY RECAP`) de la **première** exécution ? Et de la **seconde** ?
2. Le gestionnaire (*handler*) « Redémarrer SSH » s'est-il exécuté la seconde fois ? Pourquoi ?
3. Connectez-vous avec votre compte : `ssh -i ~/.ssh/padel365 <prenom>@<une IP de l'inventaire> docker --version`. Qui a installé Docker sur cette machine ?

</div>

---

## Exercice 4 : Modifier, et détecter une dérive

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Changer une valeur ne recrée pas tout : OpenTofu calcule le **plus petit écart**.
* Une modification faite **à la main** dans la console est une **dérive** : le plan suivant la signale et propose de l'annuler.

</div>

### Étape 1 : Passer à trois machines (sans appliquer)

**À faire :** calculez le plan d'un environnement à 3 machines, **sans l'appliquer**.

**Terminal `bootstrap`**

```bash
# Revient dans le code OpenTofu
cd ~/padel365/infra
# Plan avec une machine de plus : seule la différence apparaît
tofu plan -var-file=formation.tfvars -var nb_nodes=3
```

### Étape 2 : Provoquer une dérive

Un collègue « dépanne » la recette en changeant à la main l'étiquette d'une machine dans la console AWS.

**À faire :** simulez cette modification manuelle, puis demandez un plan.

**Terminal `bootstrap`**

```bash
# Identifiant AWS de la première machine, retrouvée par son nom
ID=$(aws ec2 describe-instances --filters Name=tag:Name,Values=padel365-dev-1 Name=instance-state-name,Values=running --query "Reservations[0].Instances[0].InstanceId" --output text); echo "$ID"
# Modification manuelle, hors du code : le centre de coût change
aws ec2 create-tags --resources "$ID" --tags Key=centre_cout,Value=CC-9999
# OpenTofu compare le code, l'état et la réalité
tofu plan -var-file=formation.tfvars
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Avec `nb_nodes=3`, combien de ressources sont ajoutées, modifiées, détruites ? Les deux machines existantes sont-elles touchées ?
2. Après la modification manuelle, que propose le plan ? Que ferait un `tofu apply` ?
3. Dans une organisation qui gère toute son infrastructure en code, que devient la règle « on ne modifie jamais à la main » ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

Avec `nb_nodes=3` : `Plan: 1 to add, 0 to change, 0 to destroy.` Après la dérive : `aws_instance.node[0]` en `update in-place`, `centre_cout` de `"CC-9999"` vers `"CC-1042"`, puis `Plan: 0 to add, 1 to change, 0 to destroy.`

</details>

---

## Exercice 5 : Une VM contre un conteneur

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Vous venez de créer des VM en quelques minutes, sans aucune application dedans. Un conteneur démarre en secondes et pèse quelques centaines de Mo, parce qu'il **n'embarque pas de système d'exploitation complet** : il partage le noyau de l'hôte.
* Un conteneur **n'est pas une petite VM** : c'est un processus de l'hôte, qui voit un monde restreint (*namespaces*) et consomme des ressources plafonnées (*cgroups*).

</div>

### Étape 1 : Démarrer une base PostgreSQL en conteneur

**À faire :** démarrez PostgreSQL en conteneur en chronométrant, puis lisez ses journaux.

**Terminal `bootstrap`**

```bash
# Télécharge l'image une fois (le téléchargement n'est pas le démarrage)
docker pull -q postgres:17-alpine
# Démarre PostgreSQL en arrière-plan (-d) et mesure le temps de la commande
time docker run -d --name db-test -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Affiche les 3 dernières lignes de son journal : aucun fichier à ouvrir
sleep 8; docker logs db-test 2>&1 | tail -3
# Affiche la taille de l'image
docker images postgres:17-alpine
```

**À faire :** comparez avec une VM : affichez la taille du disque de l'image Ubuntu utilisée par `bootstrap` et par les nœuds du cluster.

**Terminal `bootstrap`**

```bash
# Identifiant de l'image Ubuntu 24.04 publiée par Canonical pour EC2
AMI=$(aws ssm get-parameter --name /aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id --query Parameter.Value --output text)
# Taille minimale du disque de cette image de VM, en Gio
aws ec2 describe-images --image-ids "$AMI" --query "Images[0].BlockDeviceMappings[0].Ebs.VolumeSize"
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

`docker run` rend la main en moins d'une seconde ; le journal se termine par `database system is ready to accept connections`. L'image `postgres:17-alpine` pèse quelques centaines de Mo, l'image de VM Ubuntu demande un disque de **8 Gio**, sans aucune application installée.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de temps a pris `tofu apply` pour vos deux VM (exercice 2), et `docker run` pour le conteneur ? Pour absorber un pic de trafic en quelques secondes, que choisiriez-vous ?

</div>

### Étape 2 : Le même noyau, un simple processus

**À faire :** comparez le noyau vu par le conteneur et celui de l'hôte, puis retrouvez le conteneur parmi les processus de `bootstrap`.

**Terminal `bootstrap`**

```bash
# Version du noyau vue depuis l'intérieur du conteneur
docker exec db-test uname -r
# Version du noyau de bootstrap
uname -r
# Processus du conteneur, vus par Docker
docker top db-test
# Les mêmes processus, vus par l'hôte : ce sont des processus ordinaires
ps -ef | grep "postgres:" | grep -v grep | head -5
```

**À faire :** affichez les espaces de noms du processus principal du conteneur et comparez-les à ceux de votre shell.

**Terminal `bootstrap`**

```bash
# Numéro (PID) du processus principal du conteneur, vu de l'hôte
PID=$(docker inspect -f '{{.State.Pid}}' db-test); echo "$PID"
# Ses espaces de noms : réseau, processus, montages, nom d'hôte...
sudo ls -l /proc/$PID/ns
# Ceux de votre propre shell, pour comparaison
ls -l /proc/$$/ns
# Les processus que le conteneur voit : seulement les siens, numérotés à partir de 1
docker exec db-test ps
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Les deux `uname -r` affichent-ils le même noyau ? Qu'est-ce que cela implique pour un conteneur Windows sur un hôte Linux ?
2. Quels espaces de noms (`net`, `pid`, `mnt`, `uts`…) ont un numéro **différent** entre le conteneur et votre shell ? Que « cache »-t-on au conteneur avec chacun ?
3. Dans le conteneur, quel est le PID de `postgres` ? Et vu de l'hôte ?

</div>

### Étape 3 : Plafonner les ressources

**À faire :** lancez un second conteneur limité à 64 Mo de mémoire et à un demi-processeur (il exécute `sleep` au lieu de PostgreSQL), puis vérifiez la limite appliquée par le noyau.

**Terminal `bootstrap`**

```bash
# Conteneur limité à 64 Mio de mémoire et 0,5 processeur, qui ne fait qu'attendre (sleep)
docker run -d --name limite --memory 64m --cpus 0.5 postgres:17-alpine sleep 3600
# Consommation instantanée des deux conteneurs (colonne MEM USAGE / LIMIT)
docker stats --no-stream db-test limite
# La limite telle que le noyau l'applique (cgroup v2), en octets
docker exec limite cat /sys/fs/cgroup/memory.max
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

`docker stats` affiche pour `limite` une limite de `64MiB`, et pour `db-test` toute la mémoire de `bootstrap`. `memory.max` vaut `67108864` (64 × 1 024 × 1 024).

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Sans `--memory`, quelle quantité de mémoire un conteneur peut-il consommer ? Quel risque pour les autres conteneurs du même hôte ?
2. Kubernetes fixe ces mêmes limites avec `resources.limits` (module 3). Quelle conséquence si un conteneur dépasse sa limite de mémoire ?

</div>

### Étape 4 : Jeter le conteneur

**À faire :** supprimez les deux conteneurs en chronométrant.

**Terminal `bootstrap`**

```bash
# Supprime de force les deux conteneurs et mesure le temps
time docker rm -f db-test limite
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de temps a pris la suppression ? Qu'est devenue la base de données créée dans `db-test` ? Pourquoi est-ce voulu (facteur 9) ?
2. Que faudrait-il pour qu'un conteneur offre l'**isolation** d'une VM (par exemple pour héberger le code de plusieurs clients) ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : les « pets » et le « cattle »</strong></summary>

Lancez cinq conteneurs identiques, numérotés, puis supprimez-les tous en une commande :

```bash
# Cinq conteneurs identiques, nommés troupeau-1 à troupeau-5
for i in 1 2 3 4 5; do docker run -d --name troupeau-$i -e POSTGRES_PASSWORD=x postgres:17-alpine; done
# Les supprime tous par leur nom
docker rm -f $(docker ps -aq --filter name=troupeau-)
```

Aucun n'a été « soigné » : c'est le principe du bétail (*cattle*). C'est l'exercice « pets ou cattle » de l'Atelier 01, avec de vrais conteneurs ; l'orchestrateur du chapitre 3 le fera à votre place.

</details>

---

## Exercice 6 : Détruire

**À faire :** supprimez tout l'environnement, puis prouvez que l'état est vide.

**Terminal `bootstrap`**

```bash
# Détruit tout ce que l'état connaît (répondez yes)
tofu destroy -var-file=formation.tfvars
# Liste les ressources connues de l'état : plus rien
tofu state list
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Comment OpenTofu sait-il quoi détruire, sans toucher à `bootstrap` ni à votre cluster, qui sont dans le même compte AWS ?
2. Un environnement de recette qu'on détruit chaque soir et qu'on recrée chaque matin : quel gain pour la facture ? Quelle condition pour que ce soit possible ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : un autre environnement, le même code</strong></summary>

`recette.tfvars` décrit un autre environnement avec le même code. Comparez : `diff formation.tfvars recette.tfvars`. Seules les **valeurs** changent : c'est le même principe que les fichiers de valeurs Helm de l'Atelier 08.

</details>

---

## À retenir

* Un conteneur démarre en secondes et pèse des centaines de Mo, contre des Go et des minutes pour une VM : il **partage le noyau** de l'hôte.
* Un conteneur est un **processus** isolé par les **namespaces** (ce qu'il voit) et limité par les **cgroups** (ce qu'il consomme) ; l'isolation d'une VM reste plus forte (micro-VM, gVisor pour s'en approcher).
* L'**Infrastructure as Code** fait de l'environnement un produit **jetable et reproductible** : créé, modifié et détruit par le même code, relu et versionné comme l'application.
* OpenTofu (Terraform) **crée** l'infrastructure de façon déclarative ; `plan` montre l'écart avant d'agir, l'**état** permet de ne changer que cet écart.
* Ansible **configure** des machines existantes de façon **idempotente** : relancé, il ne change rien (`changed=0`).
* Les **étiquettes** posées une fois (`default_tags`) attribuent chaque coût à un projet et à un centre de coût.
* Une modification manuelle est une **dérive**, détectée au plan suivant : on ne soigne plus les serveurs, on les remplace.

L'infrastructure se recrée en quelques minutes. Mais l'application, elle, s'installe encore différemment sur chaque machine (« Java 21 chez Léa, Java 17 sur le serveur ») : l'Atelier 03 l'emballe dans des **images de conteneur**.

---

## Critères de Validation (Checklist)

- [ ] `docker run` de PostgreSQL a rendu la main en quelques secondes ; vous l'avez comparé au temps de `tofu apply`.
- [ ] `uname -r` est identique dans le conteneur et sur `bootstrap`, et `memory.max` du conteneur `limite` affichait `67108864`.
- [ ] `tofu plan -var-file=formation.tfvars` annonçait `9 to add`.
- [ ] `tofu output ips` affichait deux adresses, et la table AWS montrait le centre de coût `CC-1042`.
- [ ] La seconde exécution d'`ansible-playbook socle.yml` affichait `changed=0` pour les deux machines.
- [ ] Le plan à 3 machines n'ajoutait qu'une ressource ; le plan après dérive proposait de remettre `CC-1042`.
- [ ] `tofu state list` n'affiche plus rien après `tofu destroy`.

---

👉 Rendez-vous à l'[Atelier 03 : Construire les images de Padel365](../03-Images-Docker/README.md).
