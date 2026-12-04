# Atelier 00 : Préparer l'environnement — `bootstrap`, cluster et usine logicielle

### Objectifs Pédagogiques :
* **Lancer** depuis **AWS CloudShell**, dans votre navigateur, le poste de travail EC2 **`bootstrap`** et un cluster **Kubeadm** de 3 nœuds (1 control plane, 2 workers).
* **Compléter** l'outillage de `bootstrap` pour toute la formation : OpenTofu, Ansible, Trivy, Cosign, k6, CLI Argo CD, et le dépôt de la formation dans `~/formation`.
* **Se connecter** à l'usine logicielle partagée du formateur : GitLab, Jenkins, SonarQube.
* **Maîtriser** le coût de l'environnement : arrêt le soir, reprise le matin, destruction en fin de formation.

> Programme MG7080 : préparation de l'environnement des ateliers 01 à 08

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Outils :** un navigateur. Rien ne s'installe sur votre poste.
* **Fournis par le formateur :** votre accès **AWS Academy Learner Lab**, votre identifiant sur l'usine et un mot de passe **par service** (GitLab, Jenkins, SonarQube).
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** (le terminal de la console AWS) ou **Terminal `bootstrap`** (ouvert depuis CloudShell avec `ssh bootstrap`).

</div>

---

## Contexte Métier

L'équipe Padel365 (une API Spring Boot, un frontend React, une base PostgreSQL) veut industrialiser sa façon de livrer : versionner, conteneuriser, déployer sur Kubernetes, automatiser les tests, décrire l'infrastructure en code, sécuriser et superviser. Pour cela, il faut un environnement identique pour tous, quel que soit le poste : même les PC d'entreprise les plus verrouillés (SSH sortant bloqué, aucun droit d'installation) n'ont besoin que d'un navigateur.

```text
Votre navigateur -> AWS CloudShell -> ssh bootstrap -> cluster kubeadm (k8s-control, k8s-worker-1, k8s-worker-2)
                                           |
                                           +--> usine partagée du formateur (HTTPS) : GitLab + registre · Jenkins · SonarQube
```

| Qui ? | Fait quoi ? |
| :--- | :--- |
| **Vous** (CloudShell) | Lancez `bootstrap` en une commande, puis complétez son outillage en une autre. |
| **Le lanceur** (dans CloudShell) | Crée `bootstrap` (Ubuntu 24.04, `t3.large`, adresse IP fixe, rôle IAM `LabInstanceProfile`), autorise la clé SSH de CloudShell et crée le raccourci `ssh bootstrap`. |
| **`bootstrap-ec2.sh`** (premier démarrage de `bootstrap`) | Installe Docker, Minikube, `kubectl` v1.30, Terraform, AWS CLI v2, Helm, puis crée le cluster. |
| **`create-cluster.sh`** (lancé par `bootstrap-ec2.sh`) | Crée les 3 nœuds avec Terraform et assemble le cluster : `kubeadm init`, Calico, `kubeadm join`. |
| **`outils-devops.sh`** (exercice 3) | Ajoute OpenTofu, Ansible, jq, Trivy, Cosign, k6 et le CLI Argo CD, et installe le dépôt de cette formation dans `~/formation`. |
| **Le formateur** (avant la session) | Prépare l'**usine partagée** : GitLab (dépôt Padel365, Merge Requests, registre d'images), Jenkins et SonarQube. |

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Budget AWS Academy : 50 $ pour toute la formation</strong></p>

`bootstrap` (`t3.large`, environ 0,08 $/h) et les 3 nœuds du cluster sont facturés tant qu'ils tournent : arrêtez-les chaque soir (exercice 5). CloudShell est gratuit.

</div>

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Dans CloudShell, collez avec `Ctrl+Maj+V` (ou clic droit → **Coller**). Pour une commande de plusieurs lignes, CloudShell demande une confirmation : cliquez sur **Paste**.
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, puis `Ctrl+O` et `Entrée` pour enregistrer, `Ctrl+X` pour quitter.

</div>

---

## Exercice 1 : Ouvrir AWS CloudShell

### Étape 1 : Démarrer le Learner Lab

1. Sur **AWS Academy**, ouvrez le cours **AWS Academy Learner Lab** → **Modules** → **Launch AWS Academy Learner Lab**.
2. Cliquez sur **Start Lab** et attendez que le voyant passe au **vert**.
3. Cliquez sur **AWS**, le lien à gauche du voyant : la **console AWS** s'ouvre dans un nouvel onglet.

### Étape 2 : Ouvrir CloudShell

1. En haut à droite de la console, vérifiez la région : **N. Virginia** (`us-east-1`). Sinon, sélectionnez-la.
2. Cliquez sur l'icône **CloudShell** (`>_`) de la barre du haut, ou tapez « CloudShell » dans la barre de recherche. Un terminal s'ouvre en bas de la page après quelques secondes.
3. Vérifiez qu'il est connecté à votre compte du Learner Lab :

**À faire :** vérifiez que CloudShell est connecté à votre compte du Learner Lab.

**AWS CloudShell**

```bash
# Affiche l'identité AWS utilisée
aws sts get-caller-identity --query Arn --output text
```

Résultat attendu : une ligne qui contient `voclabs` (ou `LabRole`).

---

## Exercice 2 : Lancer `bootstrap` et le cluster

### Étape 1 : Lancer la création

**À faire :** lancez la création de `bootstrap` et du cluster (une seule commande à coller).

**AWS CloudShell**

```bash
# Copie les identifiants de CloudShell dans un fichier, puis lance la création de bootstrap et du cluster
( eval "$(aws configure export-credentials --format env)" && \
  printf '[default]\naws_access_key_id = %s\naws_secret_access_key = %s\naws_session_token = %s\n' \
  "$AWS_ACCESS_KEY_ID" "$AWS_SECRET_ACCESS_KEY" "$AWS_SESSION_TOKEN" > ~/.bootstrap-credentials ) && \
curl -fsSL https://raw.githubusercontent.com/Rym28/devops-mettre-en-oeuvre-une-usine-logicielle-open-source/main/labs/00-Installation-Cluster-CloudShell/scripts/launch-bootstrap.sh | AWS_SHARED_CREDENTIALS_FILE=~/.bootstrap-credentials bash
```

Les trois premières lignes copient les identifiants de CloudShell dans le fichier `~/.bootstrap-credentials` : aucune clé à recopier. La dernière lance le lanceur, qui lit ce fichier. En deux minutes environ, il :

1. crée le groupe de sécurité `bootstrap-sg` (SSH) ;
2. lance l'instance `bootstrap` (Ubuntu 24.04, `t3.large`, 30 Gio, rôle IAM **`LabInstanceProfile`**) et lui attribue une **adresse IP fixe** (Elastic IP) ;
3. crée la clé SSH de CloudShell (`~/.ssh/bootstrap_ed25519`), l'autorise sur `bootstrap` et ajoute le raccourci **`bootstrap`** à `~/.ssh/config` ;
4. affiche le journal d'installation de l'instance.

Le lanceur, `launch-bootstrap.sh`, est dans le dossier `scripts/` de cet atelier. Quand il affiche « `ssh bootstrap` fonctionne depuis votre poste », comprenez « depuis CloudShell ».

| Commande **AWS CloudShell** | Effet |
| :--- | :--- |
| `ssh bootstrap` | Ouvre un terminal sur `bootstrap` (sortie : `exit`) |
| `ssh bootstrap <commande>` | Exécute une commande sur `bootstrap`, par exemple `ssh bootstrap kubectl get nodes` |

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Commande relançable</strong></p>

Si `bootstrap` existe déjà, le lanceur la redémarre au lieu d'en créer une seconde : c'est aussi la commande du matin. Le fichier d'identifiants est régénéré à chaque lancement.

</div>

<details class="tip" markdown>
<summary><strong>Indice : le lanceur échoue</strong></summary>

* « AWS refuse les identifiants » : la session du Learner Lab est arrêtée ou expirée. Relancez **Start Lab**, rouvrez la console et CloudShell (exercice 1), puis relancez la commande.
* « AWS refuse les identifiants » alors que la session est démarrée : vous n'avez collé que la ligne `curl …`. Ce sont les trois lignes du début qui renouvellent le fichier d'identifiants : collez la commande **entière**.
* « Identifiants introuvables dans /home/ubuntu/.bootstrap-credentials » : vous êtes dans le terminal `bootstrap` (invite `ubuntu@bootstrap:~$`). Le lanceur ne fonctionne que dans CloudShell : tapez `exit`, puis relancez la commande.
* `export-credentials` inconnu : l'AWS CLI de CloudShell est trop ancienne. Menu **Actions** → **Restart**, puis relancez la commande.
* Type d'instance refusé : remplacez la fin de la commande, `| AWS_SHARED_CREDENTIALS_FILE=~/.bootstrap-credentials bash`, par `| AWS_SHARED_CREDENTIALS_FILE=~/.bootstrap-credentials bash -s -- --type t3.medium`.

</details>

### Étape 2 : Laisser l'installation se faire pendant le cours

Comptez 3 minutes pour les outils, puis environ 10 minutes pour le cluster : le formateur commence le cours du chapitre 1 pendant ce temps. L'installation est finie à la ligne :

```text
==> Instance bootstrap prête. Journal complet : /var/log/bootstrap-ec2.log
```

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>CloudShell se ferme après 20 à 30 minutes d'inactivité</strong></p>

L'installation continue sur `bootstrap`. Rouvrez CloudShell (icône `>_`) et reprenez le suivi (`Ctrl+C` pour en sortir) :

**À faire :** reprenez le suivi de l'installation.

**AWS CloudShell**

```bash
# Affiche en continu le journal d'installation de bootstrap
ssh bootstrap sudo tail -n 30 -f /var/log/bootstrap-ec2.log
```

Votre dossier personnel de CloudShell (clé SSH, raccourci `ssh bootstrap`) est conservé d'une session à l'autre, **dans la même région**.

</div>

<details class="tip" markdown>
<summary><strong>Indice : <code>ssh bootstrap</code> ne répond pas</strong></summary>

* `Could not resolve hostname bootstrap` : le raccourci n'existe pas dans ce CloudShell (autre région que `us-east-1`, ou CloudShell réinitialisé) ; relancez la commande de l'étape 1.
* `Permission denied (publickey)` : relancez la commande de l'étape 1, qui réautorise la clé de CloudShell.
* `Connection timed out` : `bootstrap` est arrêtée ; relancez la commande de l'étape 1.

</details>

<details class="tip" markdown>
<summary><strong>Indice : le journal affiche « La création du cluster a échoué »</strong></summary>

Relancez la création : `ssh bootstrap cluster-create`. Elle reprend là où elle s'est arrêtée.

</details>

### Étape 3 : Vérifier le cluster

**À faire :** vérifiez les nœuds et le réseau du cluster.

**AWS CloudShell**

```bash
# Liste les 3 nœuds du cluster
ssh bootstrap kubectl get nodes -o wide
# Liste les pods du réseau Calico
ssh bootstrap kubectl get pods -n calico-system
```

Résultat attendu : les 3 nœuds sont `Ready` et les pods `calico-node` sont `Running`.

```text
NAME           STATUS   ROLES           AGE   VERSION
k8s-control    Ready    control-plane   6m    v1.30.x
k8s-worker-1   Ready    <none>          4m    v1.30.x
k8s-worker-2   Ready    <none>          4m    v1.30.x
```

---

## Exercice 3 : Compléter l'outillage DevOps

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Tous les outils de la formation sont installés **une fois pour toutes** sur `bootstrap` : aucun atelier n'installe d'outil.
* `~/formation` contient désormais le dépôt de **cette** formation ; l'ancien dépôt, qui pilote le cluster, est conservé dans `~/cluster-k8s`.

</div>

### Étape 1 : Lancer `outils-devops.sh`

Attendez la ligne `Instance bootstrap prête` (exercice 2, étape 2), puis :

**À faire :** ouvrez un terminal sur `bootstrap`.

**AWS CloudShell**

```bash
# Ouvre une session SSH sur bootstrap
ssh bootstrap
```

**À faire :** lancez l'installation des outils DevOps.

**Terminal `bootstrap`**

```bash
# Télécharge et exécute le script d'installation
curl -fsSL https://raw.githubusercontent.com/Rym28/devops-mettre-en-oeuvre-une-usine-logicielle-open-source/main/labs/00-Installation-Cluster-CloudShell/scripts/outils-devops.sh | bash
```

Le script, relançable, installe les outils manquants puis remplace le dépôt `~/formation` :

| Étape du script | Effet |
| :--- | :--- |
| 1 à 6 | Ansible, jq (paquets Ubuntu), OpenTofu (dépôt officiel), Trivy, Cosign, k6, CLI Argo CD (versions fixées) |
| 7 | Met à jour le dépôt de cette formation dans `~/formation` (déjà cloné par le lanceur) et refait le raccourci `~/labs`. Sur un ancien `bootstrap` monté avec le dépôt de la formation Kubernetes, déplace ce dépôt dans `~/cluster-k8s` et y réoriente `cluster-create`, `cluster-stop` et `cluster-destroy` |

Résultat attendu, en 2 à 3 minutes : un tableau des versions, puis `==> Outillage DevOps prêt.`

<details class="tip" markdown>
<summary><strong>Indice : le script se termine par « échec(s) »</strong></summary>

* « la création du cluster est encore en cours » : le script ne touche pas au dépôt tant que le cluster se crée. Attendez la ligne `Instance bootstrap prête`, puis relancez la même commande : les outils déjà installés sont sautés.
* « clonage … impossible » : le dépôt de la formation n'est pas joignable ; prévenez le formateur, puis relancez la commande.
* Un outil en échec (`Trivy`, `k6`…) : souvent un téléchargement interrompu ; relancez la commande.

</details>

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Ne supprimez jamais <code>~/cluster-k8s</code></strong></p>

Il contient l'état Terraform et les scripts du cluster. Sans lui, `cluster-stop` et `cluster-destroy` ne fonctionnent plus, et les 3 nœuds ne peuvent plus être supprimés.

</div>

### Étape 2 : Vérifier les outils et le dépôt

**À faire :** vérifiez chaque outil, le dépôt et le cluster.

**Terminal `bootstrap`**

```bash
# Version d'OpenTofu
tofu version | head -1
# Version d'Ansible
ansible --version | head -1
# Version de Trivy
trivy --version | head -1
# Version de Cosign
cosign version | grep GitVersion
# Version de k6
k6 version
# Version du CLI Argo CD
argocd version --client --short
# Docker répond sans sudo
docker ps
# Le dépôt cloné est celui de cette formation
git -C ~/formation remote get-url origin
# Les dossiers des ateliers
ls ~/labs/
# Le cluster répond toujours
kubectl get nodes
```

Résultat attendu : chaque outil affiche sa version, `docker ps` répond sans `sudo` (un tableau vide suffit), `origin` est `https://github.com/Rym28/devops-mettre-en-oeuvre-une-usine-logicielle-open-source.git`, `~/labs/` liste les dossiers des ateliers, et le cluster répond toujours.

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Le dépôt <code>~/formation</code> est un clone Git</strong></p>

Il est mis à jour automatiquement (`git pull`) chaque fois que la commande de lancement redémarre `bootstrap`, le matin. Pour récupérer une mise à jour en cours de journée : `cd ~/formation && git pull`. Si `git pull` refuse à cause de vos modifications, `git status` les liste ; `git stash` les met de côté le temps de la mise à jour, `git stash pop` les remet.

</div>

---

## Exercice 4 : Se connecter à l'usine logicielle

L'usine est **partagée** par toute la session : vos collègues relisent vos Merge Requests dans le même GitLab, vos pipelines tournent sur le même Jenkins.

### Étape 1 : Récupérer les adresses de l'usine

Les adresses sont publiées dans le dépôt de la formation. Les ateliers suivants les utilisent dans leurs commandes : vous les chargez une seule fois, comme **variables d'environnement**.

**À faire :** téléchargez les adresses, chargez-les et affichez-les.

**Terminal `bootstrap`**

```bash
# Télécharge le fichier des adresses de l'usine
curl -fsSL https://raw.githubusercontent.com/Rym28/devops-mettre-en-oeuvre-une-usine-logicielle-open-source/main/labs/00-Installation-Cluster-CloudShell/usine.env -o ~/usine.env
# Charge ce fichier à chaque ouverture de terminal (ajouté une seule fois)
grep -q usine.env ~/.bashrc || echo '. ~/usine.env' >> ~/.bashrc
# Charge les adresses dans le terminal actuel
. ~/usine.env
# Affiche les adresses
cat ~/usine.env
```

| Variable | Service | Rôle dans la formation |
| :--- | :--- | :--- |
| `GITLAB_URL` | [**GitLab**](https://gitlab.52-1-185-78.sslip.io) | Dépôt Padel365, branches `pratique-*-depart`, Merge Requests (Atelier 01) |
| `REGISTRE` | **Registre d'images** (intégré à GitLab) | Images Docker (Ateliers 02 à 08). Ne s'ouvre pas dans le navigateur |
| `JENKINS_URL` | [**Jenkins**](https://jenkins.52-44-165-100.sslip.io) | Pipelines d'intégration continue (Ateliers 04 et 07) |
| `SONAR_URL` | [**SonarQube**](https://sonar.52-44-165-100.sslip.io) | Qualité et sécurité du code (Atelier 07) |

**À faire :** vérifiez que les quatre serveurs répondent.

**Terminal `bootstrap`**

```bash
# Affiche le code HTTP renvoyé par chaque adresse
for u in "$GITLAB_URL" "https://$REGISTRE/v2/" "$JENKINS_URL" "$SONAR_URL"; do
  echo "$u : $(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$u")"
done
```

Résultat attendu : un code différent de `000` et inférieur à `500` sur chaque ligne (par exemple `302`, `401` ou `403` : le serveur répond et demande de se connecter). Si vous voyez `???` ou `000`, l'usine n'est pas encore en ligne : relancez les commandes ci-dessus un peu plus tard.

Ces adresses sont **fixes** : elles restent les mêmes pendant toute la formation. Ce fichier ne contient que des adresses : n'y écrivez **ni mot de passe, ni jeton**.

### Étape 2 : Ouvrir les trois services

**À faire :** dans le navigateur de **votre poste**, ouvrez un onglet par service, avec l'adresse affichée à l'étape 1, et connectez-vous. Votre identifiant est le même partout (exemple : `lea`), mais chaque service a **son propre mot de passe**.

Votre identifiant et vos trois mots de passe vous sont remis par le formateur, **en privé** : ils ne figurent dans aucun fichier du dépôt. Vous ne les avez pas ? Demandez-les avant de continuer.

| Service | Ce que vous saisissez | Vous êtes connecté quand… |
| :--- | :--- | :--- |
| **GitLab** | *Username* : votre identifiant ; *Password* : le mot de passe **GitLab**, puis *Sign in* | votre avatar s'affiche et le projet `padel365/padel365` s'ouvre à l'adresse `<adresse GitLab>/padel365/padel365` |
| **Jenkins** | *Username* : votre identifiant ; *Password* : le mot de passe **Jenkins**, puis *Sign in* | le tableau de bord s'affiche, avec votre identifiant en haut de la page |
| **SonarQube** | *Login* : votre identifiant ; *Password* : le mot de passe **SonarQube**, puis *Log in* | la page des projets s'affiche (elle peut être vide) |

Si un service demande de changer le mot de passe, choisissez-en un nouveau et notez-le.

<details class="warning" markdown>
<summary><strong>Vous ne parvenez pas à vous connecter ?</strong></summary>

* **Page introuvable ou délai dépassé :** comparez l'adresse à celle qu'affiche `cat ~/usine.env`. Si elle est exacte, l'usine est arrêtée : prévenez le formateur.
* **Mot de passe refusé :** vous utilisez peut-être celui d'un autre service. Recopiez-le sans espace avant ni après.
* **Avertissement de certificat :** vérifiez que l'adresse commence par `https://` et n'entrez pas votre mot de passe ; prévenez le formateur.
* **Projet Padel365 absent (erreur 404) :** vous n'êtes pas connecté, ou votre compte n'a pas été ajouté au projet : prévenez le formateur.

</details>

### Étape 3 : Créer votre jeton d'accès GitLab

Git, sur `bootstrap`, s'authentifie auprès de GitLab avec un **jeton d'accès personnel**, pas avec votre mot de passe :

1. GitLab → votre avatar (en haut à droite) → *Edit profile* → menu *Access* → *Personal access tokens* ;
2. *Generate token* → *Legacy token* ;
3. nom `formation`, portées `read_repository`, `write_repository`, `read_registry` et `write_registry` (dépôt Git et registre d'images), puis *Generate token* ;
4. copiez le jeton tout de suite : GitLab ne l'affichera plus. Gardez-le pour toute la formation, sans jamais l'écrire dans un fichier du dépôt.

### Étape 4 : Ouvrir une application dans votre navigateur

Les NodePorts du cluster (`30000-32767`) sont ouverts sur Internet. Affichez les IP publiques des nœuds :

**À faire :** relevez les adresses publiques des nœuds.

**AWS CloudShell**

```bash
# Nom et IP publique de chaque nœud en marche, en tableau
aws ec2 describe-instances --filters Name=tag:Name,Values=k8s-control,k8s-worker-1,k8s-worker-2 Name=instance-state-name,Values=running --query "Reservations[].Instances[].[Tags[?Key=='Name']|[0].Value,PublicIpAddress]" --output table
```

Une application exposée par un NodePort s'ouvre ensuite à l'adresse `http://<IP publique d'un nœud>:<NodePort>`. Les ateliers indiquent le NodePort à utiliser.

<details class="tip" markdown>
<summary><strong>Secours : le réseau de l'entreprise bloque les NodePorts</strong></summary>

Vérifiez d'abord, depuis CloudShell, que l'application répond : `curl -s -o /dev/null -w "%{http_code}\n" http://<IP publique d'un nœud>:<NodePort>` doit afficher `200`. Si c'est le cas, c'est votre réseau qui bloque les ports `30000-32767` : faites passer l'application par le port **80** de `bootstrap`.

1. Ouvrez le port 80 de `bootstrap` (une seule fois) et affichez son adresse :

    **À faire :** ouvrez le port et relevez l'adresse.

    **AWS CloudShell**

    ```bash
    # Ouvre le port 80 de bootstrap
    aws ec2 authorize-security-group-ingress --group-name bootstrap-sg --protocol tcp --port 80 --cidr 0.0.0.0/0
    # Adresse publique de bootstrap
    aws ec2 describe-instances --filters Name=tag:Name,Values=bootstrap Name=instance-state-name,Values=running --query "Reservations[0].Instances[0].PublicIpAddress" --output text
    ```

    Si la première commande répond `InvalidPermission.Duplicate`, le port est déjà ouvert : continuez.

2. Dans le **Terminal `bootstrap`**, ouvrez un tunnel vers le Service, et laissez le terminal ouvert. Pour le frontend Padel365 :

    **À faire :** ouvrez le tunnel.

    ```bash
    # Relie le port 80 de bootstrap au frontend Padel365
    sudo kubectl --kubeconfig /home/ubuntu/.kube/config port-forward --address 0.0.0.0 -n padel365-dev svc/padel365-web 80:80
    ```

    `sudo` permet d'écouter sur le port 80 ; `--kubeconfig` redonne à `kubectl`, lancé en root, votre configuration ; `--address 0.0.0.0` accepte les connexions venues d'Internet. Pour un autre service, remplacez la fin (`-n <namespace> svc/<service> 80:<port du service>`).

3. Ouvrez `http://<IP de bootstrap>` (sans numéro de port). `Ctrl+C` ferme le tunnel ; un seul tunnel à la fois sur le port 80. En fin de formation, refermez le port : `aws ec2 revoke-security-group-ingress --group-name bootstrap-sg --protocol tcp --port 80 --cidr 0.0.0.0/0`.

</details>

---

## Exercice 5 : Maîtriser le budget

| Moment | Commande **AWS CloudShell** |
| :--- | :--- |
| **Le soir** | `ssh bootstrap cluster-stop --all` (arrête les 3 nœuds, puis `bootstrap` une minute plus tard) |
| **Le matin** | Section « Reprendre le travail » à la fin de l'atelier |
| **Fin de formation** | 1. `ssh bootstrap cluster-destroy -y` (supprime les 3 nœuds) ; 2. la commande ci-dessous (supprime `bootstrap`, son adresse IP fixe et `bootstrap-sg`) |

**À faire :** en fin de formation, après `cluster-destroy`, supprimez `bootstrap`. Cette commande se lance dans **CloudShell**, pas dans le terminal `bootstrap` : si l'invite affiche `ubuntu@bootstrap:~$`, tapez d'abord `exit`.

**AWS CloudShell**

```bash
# Supprime bootstrap, son adresse IP fixe et son groupe de sécurité
( eval "$(aws configure export-credentials --format env)" && \
  printf '[default]\naws_access_key_id = %s\naws_secret_access_key = %s\naws_session_token = %s\n' \
  "$AWS_ACCESS_KEY_ID" "$AWS_SECRET_ACCESS_KEY" "$AWS_SESSION_TOKEN" > ~/.bootstrap-credentials ) && \
curl -fsSL https://raw.githubusercontent.com/Rym28/devops-mettre-en-oeuvre-une-usine-logicielle-open-source/main/labs/00-Installation-Cluster-CloudShell/scripts/launch-bootstrap.sh | AWS_SHARED_CREDENTIALS_FILE=~/.bootstrap-credentials bash -s -- --destroy
```

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Ne supprimez pas <code>bootstrap</code> avant le cluster</strong></p>

L'état Terraform du cluster et la clé SSH des nœuds sont sur le disque de `bootstrap`, dans `~/cluster-k8s`. L'arrêter les conserve ; la **résilier** les supprime, et les 3 nœuds ne peuvent plus être supprimés par `cluster-destroy`.

</div>

---

## À retenir

* Tout se passe dans le navigateur : **CloudShell** → `ssh bootstrap` → le cluster. Votre poste n'a besoin de rien.
* `bootstrap` porte **tous les outils** de la formation et le dépôt dans `~/formation` (raccourci `~/labs/`) ; `~/cluster-k8s` pilote le cluster et ne se supprime jamais.
* L'**usine partagée** du formateur (GitLab, Jenkins, SonarQube) sert à toute la session ; GitLab vous authentifie par **jeton d'accès**, jamais par mot de passe dans un fichier.
* Les ressources AWS coûtent tant qu'elles tournent : **`cluster-stop --all`** chaque soir, la commande de lancement chaque matin.

L'environnement est prêt, mais l'équipe Padel365 travaille encore à l'ancienne : chacun pousse directement sur la branche principale, sans relecture, et personne ne sait quelle version tourne. L'Atelier 01 met en place un **workflow Git collaboratif**.

---

## Critères de Validation (Checklist)

- [ ] Dans CloudShell, `aws sts get-caller-identity --query Arn --output text` contient `voclabs` ou `LabRole`.
- [ ] Dans CloudShell, `ssh bootstrap kubectl get nodes` affiche `k8s-control`, `k8s-worker-1` et `k8s-worker-2` à l'état `Ready`.
- [ ] Dans le terminal `bootstrap`, `outils-devops.sh` s'est terminé par `==> Outillage DevOps prêt.`
- [ ] Dans le terminal `bootstrap`, `git -C ~/formation remote get-url origin` affiche le dépôt de cette formation, et `ls ~/labs/` liste les ateliers.
- [ ] Vous vous connectez à GitLab, Jenkins et SonarQube, et votre jeton GitLab est créé et noté.
- [ ] Dans un **nouveau** terminal `bootstrap`, `echo $GITLAB_URL $REGISTRE` affiche les adresses de l'usine.

---

## Reprendre le travail : chaque matin ou après expiration de la session AWS Academy

La session du Learner Lab dure 4 heures. Quand elle expire, ou le matin après `ssh bootstrap cluster-stop --all`, vos instances, leurs disques et tout le cluster sont conservés. Ne recréez rien : les commandes ci-dessous ne font que redémarrer ce qui est arrêté.

### Étape 1 : Redémarrer le Learner Lab et CloudShell

**Start Lab**, voyant **vert**, lien **AWS**, puis CloudShell en région `us-east-1` (exercice 1).

### Étape 2 : Redémarrer `bootstrap`

Relancez la commande de l'étape 1 de l'exercice 2, sans rien changer. Résultat attendu : `bootstrap existe déjà (…) : redémarrage`, puis `Dépôt ~/formation de bootstrap mis à jour (git pull)`.

### Étape 3 : Redémarrer les nœuds du cluster

**À faire :** redémarrez les nœuds.

**AWS CloudShell**

```bash
# Redémarre les nœuds arrêtés, sans rien recréer
ssh bootstrap cluster-create
```

Le script redémarre les 3 nœuds arrêtés et saute les étapes déjà faites : comptez 2 à 3 minutes. Résultat attendu : `Cluster prêt`. Vérifiez ensuite avec `ssh bootstrap kubectl get nodes` : vos objets des ateliers précédents sont toujours en place.

### Étape 4 : Vérifier l'accès à l'usine

L'usine garde les mêmes adresses et le formateur la relance : vous n'avez rien à reconfigurer.

**À faire :** ouvrez le terminal `bootstrap` (`ssh bootstrap`), puis vérifiez que GitLab répond.

**Terminal `bootstrap`**

```bash
# Affiche le code HTTP de GitLab : 200 ou 302 = disponible
curl -s -o /dev/null -w '%{http_code}\n' --max-time 10 "$GITLAB_URL"
```

<details class="tip" markdown>
<summary><strong>Indice : la reprise échoue</strong></summary>

* **GitLab renvoie `000` ou `502`** : l'usine démarre encore. Patientez ; si cela dure, prévenez le formateur.
* **« AWS refuse les identifiants »** : la session n'est pas démarrée. Refaites l'étape 1, puis l'étape 2.
* **Nœuds `NotReady` après 5 minutes** : `ssh bootstrap kubectl get pods -n calico-system`, puis relancez `ssh bootstrap cluster-create`.
* **`Could not resolve hostname bootstrap`** : CloudShell est ouvert dans une autre région que `us-east-1`.

</details>

---

👉 Rendez-vous à l'[Atelier 01 : Workflow collaboratif avec Git](../01-Git-Workflow-Collaboratif/README.md).
