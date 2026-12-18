# Reproduire l'usine de la formation

Cette page est une **note pour après la formation**. Elle sert si vous voulez recréer, dans votre propre compte AWS, la même usine que celle du formateur : GitLab, registre d'images, GitLab Runner, et en option Jenkins et SonarQube. Elle ne fait partie d'aucun atelier.

Le code est dans le dépôt de la formation, dossier [`labs/usine-formateur`](https://github.com/Rym28/Conteneurisation-et-orchestration-des-applications-modernes/tree/main/labs/usine-formateur) :

| Fichier | Rôle |
| :--- | :--- |
| `terraform/` | Les 2 machines (`usine-gitlab`, `usine-ci`), leurs adresses IP fixes et leur groupe de sécurité ; au premier démarrage, chaque machine installe Docker puis lance ses services |
| `terraform/gitlab/compose.yaml` | GitLab CE et son registre d'images, avec des certificats Let's Encrypt |
| `terraform/ci/` | Jenkins et SonarQube derrière Caddy (HTTPS) |
| `scripts/preparer-gitlab.sh` | Groupe et projet `padel365/padel365`, un compte par personne, dépôt poussé, branches protégées |
| `labs/00-Installation-Cluster-CloudShell/scripts/usine.sh` | Démarre, arrête et vérifie l'usine ; installe le GitLab Runner s'il manque |
| `scripts/preparer-jetons.sh`, `scripts/configurer-ci.sh`, `scripts/publier-images.sh` | Facultatifs : jetons de Jenkins, comptes SonarQube, publication des images |

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Avant de commencer</strong></p>

* L'usine coûte de l'argent tant qu'elle tourne : 2 machines `t3.large`. Arrêtez-la le soir (`bash usine.sh arreter`) et détruisez-la quand vous n'en avez plus besoin (dernière étape).
* Aucun mot de passe n'est écrit dans ces fichiers. Terraform les tire au hasard et les garde dans son état (`terraform.tfstate`) : ne versionnez jamais ce fichier.
* Les commandes ci-dessous supposent un compte **AWS Academy Learner Lab**, en région `us-east-1`, avec sa clé `labsuser.pem`. Dans un autre compte AWS, donnez votre propre paire de clés avec `-var key_name=…`.

</div>

## Étape 1 : Garder le dépôt Padel365 (pendant la formation)

À faire **avant la fin de la formation**, tant que l'usine du formateur répond. Le dépôt, avec toutes ses branches `pratique-*`, est rangé dans un seul fichier, `padel365.bundle`.

**Terminal `bootstrap`**

```bash
# Copie complète du dépôt : toutes les branches (identifiant et jeton GitLab demandés)
git clone --mirror $GITLAB_URL/padel365/padel365.git
# Range tout le dépôt dans un seul fichier
git -C padel365.git bundle create ~/padel365.bundle --all
# Vérifie : le fichier existe et liste les branches
git bundle list-heads ~/padel365.bundle
```

Copiez ensuite `padel365.bundle` sur votre poste (par exemple avec `scp`) : votre `bootstrap` disparaît avec votre environnement AWS.

## Étape 2 : Créer les machines

Depuis un `bootstrap` de la formation (il a Terraform, l'AWS CLI et le dépôt dans `~/formation`) :

**Terminal `bootstrap`**

```bash
# Met à jour le dépôt de la formation, puis entre dans le dossier de l'usine
git -C ~/formation pull
cd ~/formation/labs/usine-formateur/terraform
# Prépare Terraform (téléchargement du fournisseur AWS)
terraform init
# Crée les 2 machines ; cidr_admin = votre adresse, seule autorisée en SSH
terraform apply -var cidr_admin="$(curl -s https://checkip.amazonaws.com)/32" -var 'stagiaires=["moi"]'
# Affiche les adresses de votre usine
terraform output urls
```

Au premier démarrage, GitLab met **5 à 10 minutes** à répondre. Le mot de passe du compte `root` de GitLab : `terraform output -raw mot_de_passe_root_gitlab`.

## Étape 3 : Préparer GitLab

Créez sur votre poste un fichier `stagiaires.txt`, une ligne par personne, au format `identifiant;Prénom Nom;email`, par exemple `moi;Prénom Nom;prenom.nom@exemple.fr`. Déposez `stagiaires.txt`, `padel365.bundle` et `labsuser.pem` (*AWS Details* → *Download PEM*) dans votre dossier personnel de `bootstrap`, puis :

**Terminal `bootstrap`, dossier `~`**

```bash
# Adresse de usine-gitlab
cd ~
IP=$(aws ec2 describe-addresses --filters Name=tag:Name,Values=usine-gitlab --query 'Addresses[0].PublicIp' --output text)
# Copie le script, la liste et le dépôt sur la machine
chmod 600 labsuser.pem
scp -i labsuser.pem ~/formation/labs/usine-formateur/scripts/preparer-gitlab.sh stagiaires.txt padel365.bundle ubuntu@$IP:
# Lance la préparation sur la machine
ssh -i labsuser.pem ubuntu@$IP bash preparer-gitlab.sh stagiaires.txt
# Récupère les mots de passe initiaux (identifiant;mot de passe), puis efface-les de la machine
scp -i labsuser.pem ubuntu@$IP:comptes-gitlab.csv .
ssh -i labsuser.pem ubuntu@$IP rm comptes-gitlab.csv
```

Le message `Dépôt gitops : gitops.bundle absent, rien de poussé` est normal : ce dépôt ne sert pas à cette formation.

## Étape 4 : Démarrer l'usine et installer le runner

**AWS CloudShell** (ou Git Bash), dans le dossier qui contient `labsuser.pem` :

```bash
# Télécharge le script de pilotage de l'usine
curl -fsSL https://raw.githubusercontent.com/Rym28/Conteneurisation-et-orchestration-des-applications-modernes/main/labs/00-Installation-Cluster-CloudShell/scripts/usine.sh -o usine.sh
# Démarre l'usine, attend GitLab et le registre, puis installe le GitLab Runner
bash usine.sh demarrer
```

`==> Usine prête.` : les pipelines de l'Atelier 05 peuvent tourner.

## Étape 5 : Publier les images de départ

Les Ateliers 06 à 08 déploient les images `api` et `web` en version `1.4.0` et `1.4.1`. Construisez-les une fois depuis `main`.

**Terminal `bootstrap`**

```bash
# Adresses de votre usine (à la place de celles de la formation)
G=$(aws ec2 describe-addresses --filters Name=tag:Name,Values=usine-gitlab --query 'Addresses[0].PublicIp' --output text | tr . -)
# Récupère main depuis votre GitLab (identifiant et mot de passe de comptes-gitlab.csv)
git clone https://gitlab.$G.sslip.io/padel365/padel365.git padel365-images
cd padel365-images
# Connexion au registre (mêmes identifiants)
docker login registry.$G.sslip.io
# Construit puis publie api et web, en 1.4.0 et 1.4.1
docker build -t registry.$G.sslip.io/padel365/padel365/api:1.4.0 api
docker build -t registry.$G.sslip.io/padel365/padel365/web:1.4.0 web
docker tag registry.$G.sslip.io/padel365/padel365/api:1.4.0 registry.$G.sslip.io/padel365/padel365/api:1.4.1
docker tag registry.$G.sslip.io/padel365/padel365/web:1.4.0 registry.$G.sslip.io/padel365/padel365/web:1.4.1
docker push registry.$G.sslip.io/padel365/padel365/api:1.4.0
docker push registry.$G.sslip.io/padel365/padel365/web:1.4.0
docker push registry.$G.sslip.io/padel365/padel365/api:1.4.1
docker push registry.$G.sslip.io/padel365/padel365/web:1.4.1
```

## Étape 6 : Brancher votre `bootstrap` sur votre usine

Les ateliers lisent les adresses de l'usine dans le fichier `usine.env` du dépôt de la formation. Remplacez-y les adresses de la formation par les vôtres :

**Terminal `bootstrap`**

```bash
# Adresses de vos 2 machines, au format des noms sslip.io (3-91-10-20)
G=$(aws ec2 describe-addresses --filters Name=tag:Name,Values=usine-gitlab --query 'Addresses[0].PublicIp' --output text | tr . -)
C=$(aws ec2 describe-addresses --filters Name=tag:Name,Values=usine-ci --query 'Addresses[0].PublicIp' --output text | tr . -)
# Remplace les adresses de la formation dans usine.env
sed -i "s/44-221-116-169/$G/g; s/18-235-223-133/$C/g" ~/formation/labs/00-Installation-Cluster-CloudShell/usine.env
# Recharge le terminal, puis vérifie : vos adresses s'affichent
source ~/.bashrc
echo $GITLAB_URL $REGISTRE
```

## Facultatif : Jenkins et SonarQube

Ils tournent déjà sur `usine-ci` (étape 2), mais sans jetons. Pour l'Atelier 05, partie 2, enchaînez sur les machines :

1. sur `usine-gitlab` : `bash preparer-jetons.sh jenkins.<ip-ci>.sslip.io`, puis copiez ses 4 lignes dans `/opt/usine/jenkins.env` de `usine-ci` ;
2. sur `usine-ci` : `sudo SONAR_ADMIN_PASSWORD=… STAGIAIRES="moi" bash configurer-ci.sh`. Le mot de passe d'admin SonarQube est donné par `terraform output -raw mot_de_passe_admin_sonarqube`.

## Arrêter, puis tout supprimer

```bash
# Le soir : arrête les 2 machines (données et adresses conservées)
bash usine.sh arreter
# À la fin, depuis le dossier terraform : supprime machines, adresses et groupe de sécurité (irréversible)
terraform destroy -var cidr_admin="$(curl -s https://checkip.amazonaws.com)/32" -var 'stagiaires=["moi"]'
```
