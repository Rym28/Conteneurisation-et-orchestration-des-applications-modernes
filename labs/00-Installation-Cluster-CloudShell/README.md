# Atelier 00 : Préparer l'environnement — `bootstrap`, cluster Kubernetes et usine

### Objectifs Pédagogiques :
* **Lancer** en une commande, depuis **AWS CloudShell**, le poste de travail **`bootstrap`**, un cluster **Kubernetes** (kubeadm) de 3 nœuds et tous les outils de la formation.
* **Se connecter** à l'usine partagée du formateur : GitLab, son registre d'images et son exécuteur de pipelines (GitLab Runner).
* **Maîtriser** le coût de l'environnement : arrêt le soir, reprise le matin, suppression en fin de formation.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Outils :** un navigateur. Rien ne s'installe sur votre poste.
* **Fournis par le formateur :** votre accès **AWS Academy Learner Lab**, puis votre identifiant et votre mot de passe **GitLab**, sur l'**usine** qu'il a préparée pour toute la session (GitLab, registre d'images, GitLab Runner). Vous ne créez pas l'usine : vous n'avez à vous que `bootstrap` et votre cluster Kubernetes.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** (le terminal de la console AWS) ou **Terminal `bootstrap`** (ouvert depuis CloudShell avec `ssh bootstrap`). Il précise aussi le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365/infra$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

Padel365 (un frontend React servi par Nginx, une API Java Spring Boot, une base PostgreSQL) tourne encore sur la VM de son fondateur. Pendant deux jours, vous allez la faire passer de cette VM aux conteneurs, puis à Kubernetes, puis à un service de conteneurs (CaaS). Il faut d'abord un environnement identique pour tous, quel que soit le poste : même un PC d'entreprise verrouillé n'a besoin que d'un navigateur.

```text
Votre navigateur -> AWS CloudShell -> ssh bootstrap -> cluster kubeadm (k8s-control, k8s-worker-1, k8s-worker-2)
                                           |
                                           +--> usine partagée du formateur (HTTPS) : GitLab + registre d'images + GitLab Runner
```

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Budget AWS Academy : 50 $ pour toute la formation</strong></p>

`bootstrap` et les 3 nœuds du cluster sont facturés tant qu'ils tournent : arrêtez-les chaque soir (section « Le soir, le matin, la fin »). CloudShell est gratuit.

</div>

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Dans CloudShell, collez avec `Ctrl+Maj+V` (ou clic droit → **Coller**).

</div>

---

## Exercice 1 : Préparer votre environnement

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Une seule commande, lancée dans CloudShell, crée tout votre environnement et sert aussi chaque matin.
* Vous travaillez sur `bootstrap`, une machine dans le cloud, et non sur votre poste.

</div>

### Étape 1 : Ouvrir CloudShell

1. Sur **AWS Academy**, ouvrez le cours **AWS Academy Learner Lab** → **Modules** → **Launch AWS Academy Learner Lab**.

    ![AWS Academy : Modules puis Launch AWS Academy Learner Lab, encadrés](img/aws-academy-modules.png)

2. Cliquez sur **Start Lab** (encadré). Le voyant à côté de **AWS** est jaune : le lab démarre. Attendez qu'il passe au **vert** (1 à 2 minutes).

    ![Learner Lab : le bouton Start Lab encadré, le voyant AWS jaune pendant le démarrage](img/atelier00-learner-lab-start.png)

3. Voyant **vert** : cliquez sur **AWS**, le lien à gauche du voyant (encadré en rouge). La **console AWS** s'ouvre dans un nouvel onglet.

    ![Learner Lab démarré : le lien AWS et son voyant vert, encadrés en rouge](img/atelier00-learner-lab-voyant-vert.png)
4. En haut à droite de la console, vérifiez la région : **N. Virginia** (`us-east-1`).
5. Cliquez sur l'icône **CloudShell** (`>_`) de la barre du haut. Un terminal s'ouvre en bas de la page.

### Étape 2 : Lancer l'environnement

**À faire :** lancez la création de votre environnement.

**AWS CloudShell, dossier `~`**

```bash
# Crée bootstrap, le cluster et installe tous les outils de la formation
curl -fsSL https://raw.githubusercontent.com/Rym28/Conteneurisation-et-orchestration-des-applications-modernes/main/labs/00-Installation-Cluster-CloudShell/scripts/launch-bootstrap.sh | bash
```

L'installation prend environ 15 minutes : le formateur commence le module 1 pendant ce temps. Elle est finie à la ligne :

```text
==> Environnement prêt.
```

<details class="tip" markdown>
<summary><strong>Indice : la commande échoue ou CloudShell s'est fermé</strong></summary>

* **« AWS refuse les identifiants »** : la session du Learner Lab est arrêtée. **Start Lab**, rouvrez la console et CloudShell, puis relancez la commande.
* **« Vous êtes sur bootstrap »** : tapez `exit` pour revenir dans CloudShell, puis relancez la commande.
* **CloudShell s'est fermé** (inactivité) : l'installation continue sur `bootstrap`. Rouvrez CloudShell et suivez-la avec `ssh bootstrap sudo tail -f /var/log/bootstrap-ec2.log` (`Ctrl+C` pour sortir).
* **Type d'instance refusé** : ajoutez `-s -- --type t3.medium` après `bash`.

</details>

### Étape 3 : Vérifier votre environnement

**À faire :** ouvrez un terminal sur `bootstrap`.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre une session sur bootstrap (pour revenir dans CloudShell : exit)
ssh bootstrap
```

**À faire :** vérifiez le cluster, les outils et les adresses de l'usine.

**Terminal `bootstrap`, dossier `~`**

```bash
# Liste les 3 nœuds du cluster
kubectl get nodes
# Version de Docker
docker --version
# Version de Helm
helm version --short
# Version de Terraform
terraform version
# Version d'Ansible (première ligne)
ansible --version
# Affiche les adresses de GitLab et de son registre d'images
echo "GitLab   : $GITLAB_URL"
echo "Registre : $REGISTRE"
```

Résultat attendu : `k8s-control`, `k8s-worker-1` et `k8s-worker-2` à l'état `Ready`, une version pour chaque outil, puis deux adresses en `sslip.io`. Gardez l'adresse de GitLab : vous l'ouvrez à l'étape 4.

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

```text
ubuntu@bootstrap:~$ kubectl get nodes
NAME           STATUS   ROLES           AGE   VERSION
k8s-control    Ready    control-plane   12m   v1.30.x
k8s-worker-1   Ready    <none>          11m   v1.30.x
k8s-worker-2   Ready    <none>          11m   v1.30.x
Docker version 29.x
v3.x
Terraform v1.x
ansible [core 2.16.x]
  (… puis quelques lignes de configuration)
GitLab   : https://gitlab.44-221-116-169.sslip.io
Registre : registry.44-221-116-169.sslip.io
```

L'invite `ubuntu@bootstrap:~$` confirme que vous êtes sur `bootstrap`. Vos adresses peuvent différer : elles contiennent les adresses IP de l'usine de votre session.

</details>

<details class="tip" markdown>
<summary><strong>Indice : un nœud n'est pas <code>Ready</code> ou les adresses sont vides</strong></summary>

* **Nœud `NotReady`** : attendez une minute et relancez `kubectl get nodes`. Si cela dure : `cluster-create` (il reprend là où il s'est arrêté).
* **`echo` n'affiche rien** : fermez le terminal (`exit`), puis rouvrez-le avec `ssh bootstrap`.
* **`terraform` ou `ansible` introuvable** : relancez l'installation des outils, `bash ~/labs/00-Installation-Cluster-CloudShell/scripts/outils-devops.sh`.

</details>

### Étape 4 : Se connecter à l'usine

L'usine (GitLab, son registre d'images et le GitLab Runner qui exécute les pipelines) est créée par le formateur et partagée par toute la session. Il vous remet, **en privé**, votre identifiant et votre mot de passe GitLab. L'adresse est celle affichée à l'étape 3.

**À faire :** dans le navigateur de **votre poste**, ouvrez GitLab et connectez-vous avec votre identifiant et votre mot de passe.

Vous êtes connecté quand votre avatar s'affiche dans GitLab et que le projet `padel365/padel365` s'ouvre.

![GitLab connecté : l'avatar en haut à droite et le projet padel365/padel365 ouvert, encadrés](img/atelier00-gitlab-connecte.png)

**À faire :** créez votre jeton d'accès GitLab. Git, Docker et le cluster, sur `bootstrap`, l'utilisent à la place de votre mot de passe.

1. GitLab → votre avatar → *Edit profile* → *Access* → *Personal access tokens* → *Generate token* → *Legacy token* ;
2. nom `formation`, portées `read_repository`, `write_repository`, `read_registry` et `write_registry`, puis *Generate token* ;
3. copiez le jeton tout de suite : GitLab ne l'affichera plus. Gardez-le pour toute la formation, sans jamais l'écrire dans un fichier du dépôt.

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

**Point 1 :** sur la page *Personal access tokens*, le bouton *Generate token* ouvre un menu ; choisissez *Legacy token*.

![Page Personal access tokens : le bouton Generate token et l'entrée Legacy token du menu, encadrés](img/atelier00-gitlab-jeton-menu.png)

**Point 2 :** le nom du jeton. La date d'expiration proposée par défaut convient.

![Formulaire Generate legacy token : le champ Token name rempli avec formation, encadré](img/atelier00-gitlab-jeton-nom.png)

Plus bas, les quatre portées cochées, puis le bouton *Generate token*.

![Les portées read_repository, read_registry, write_repository et write_registry cochées, et le bouton Generate token, encadrés](img/atelier00-gitlab-jeton-portees.png)

</details>

<details class="tip" markdown>
<summary><strong>Indice : vous ne parvenez pas à vous connecter</strong></summary>

* **Page introuvable ou délai dépassé :** l'usine est arrêtée ; prévenez le formateur.
* **Mot de passe refusé :** respectez les majuscules ; en cas de doute, demandez au formateur de le réinitialiser.
* **Projet Padel365 absent (erreur 404) :** votre compte n'a pas été ajouté au projet ; prévenez le formateur.

</details>

---

## Le soir, le matin, la fin

Ces commandes se lancent dans **AWS CloudShell** (invite `~ $`), jamais dans le terminal `bootstrap`.

### Le soir : tout arrêter

**À faire :** arrêtez le cluster et `bootstrap` pour ne pas consommer de crédits la nuit.

**AWS CloudShell, dossier `~`**

```bash
# Arrête les 3 nœuds du cluster, puis bootstrap une minute plus tard
ssh bootstrap cluster-stop --all
```

Rien n'est supprimé : disques, cluster et dépôt sont conservés.

### Le matin : tout redémarrer

Le matin, ou quand la session du Learner Lab a expiré : **Start Lab** (voyant vert), lien **AWS**, puis CloudShell en `us-east-1`.

**À faire :** redémarrez `bootstrap` et le cluster.

**AWS CloudShell, dossier `~`**

```bash
# Redémarre bootstrap et le cluster, met à jour le dépôt de la formation
curl -fsSL https://raw.githubusercontent.com/Rym28/Conteneurisation-et-orchestration-des-applications-modernes/main/labs/00-Installation-Cluster-CloudShell/scripts/launch-bootstrap.sh | bash
```

C'est la commande de l'étape 2, sans rien changer. Résultat attendu : `==> Environnement prêt.` Vos objets des ateliers précédents sont toujours en place.

### Fin de formation : tout supprimer

**À faire :** supprimez tout votre environnement.

**AWS CloudShell, dossier `~`**

```bash
# Supprime le cluster, puis bootstrap, son adresse IP fixe et son groupe de sécurité
curl -fsSL https://raw.githubusercontent.com/Rym28/Conteneurisation-et-orchestration-des-applications-modernes/main/labs/00-Installation-Cluster-CloudShell/scripts/launch-bootstrap.sh | bash -s -- --destroy
```

Résultat attendu : `Destroy complete!` (le cluster), puis `bootstrap supprimée.` Si la commande échoue, relancez-la : elle reprend là où elle s'est arrêtée.

---

## Annexe : ouvrir une application du cluster dans votre navigateur

Les ateliers 06 à 09 vous y renvoient. Les NodePorts du cluster (`30000-32767`) sont ouverts sur Internet. Affichez les IP publiques des nœuds :

**À faire :** relevez les adresses publiques des nœuds.

**AWS CloudShell, dossier `~`**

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

## Annexe : l'éditeur des ateliers, `micro`

Les ateliers modifient des fichiers sur `bootstrap` avec **`micro`**, un éditeur dans le terminal qui reprend les raccourcis de Windows. Il est installé avec votre environnement.

**Terminal `bootstrap`**

```bash
# Ouvre (ou crée) un fichier dans micro
micro essai.txt
```

| Action | Raccourci |
| :--- | :--- |
| Enregistrer | `Ctrl+S` |
| Quitter | `Ctrl+Q` |
| Copier, couper, coller (dans micro) | `Ctrl+C`, `Ctrl+X`, `Ctrl+V` |
| Coller un texte copié dans le navigateur | `Ctrl+Maj+V` (ou clic droit → **Coller**) |
| Chercher | `Ctrl+F` |
| Annuler | `Ctrl+Z` |

La souris sélectionne du texte et place le curseur.

`micro` est réglé pour la formation à l'installation de votre environnement : un texte collé garde son indentation, `micro` n'ajoute pas tout seul de guillemets ni de parenthèses, et la touche `Tab` insère 2 espaces (YAML refuse les tabulations).

**Si `micro` est introuvable (`command not found`), ou si l'indentation se décale quand vous collez** (les lignes partent en escalier), votre environnement a été créé avant ce réglage. Relancez le script des outils, qui installe `micro` et écrit ses réglages (quelques minutes) :

**Terminal `bootstrap`**

```bash
# Met à jour la copie du dépôt de la formation
git -C ~/formation pull
# Réinstalle les outils de la formation et écrit les réglages de micro
bash ~/formation/labs/00-Installation-Cluster-CloudShell/scripts/outils-devops.sh
```

Puis, dans `micro`, supprimez le texte mal collé (`Ctrl+A` puis `Suppr`) et collez-le de nouveau.

---

## Annexe : la commande `atelier`, pour commencer n'importe quel atelier

Chaque atelier commence par une seule commande, `atelier <numéro>` (par exemple `atelier 07`), tapée dans le terminal `bootstrap`. Elle prépare tout ce que l'atelier suppose déjà en place : Padel365 cloné et à jour, sur la bonne branche, et, si besoin, les machines de l'Atelier 02 ou l'application déployée dans le cluster. Vous pouvez donc faire les ateliers **dans n'importe quel ordre**, ou en reprendre un après une absence.

Vos modifications en cours ne sont jamais perdues : la commande les range (`git stash list` pour les voir, `git stash pop` pour les reprendre).

**Si `atelier` est introuvable (`command not found`)**, votre environnement a été créé avant cette commande :

**Terminal `bootstrap`**

```bash
# Met à jour la copie du dépôt de la formation
git -C ~/formation pull
# Recharge la configuration du terminal
source ~/.bashrc
```

---

## À retenir

* Tout se passe dans le navigateur : **CloudShell** → `ssh bootstrap` → le cluster. Votre poste n'a besoin de rien.
* **Une seule commande** crée l'environnement, le redémarre chaque matin et, avec `--destroy`, le supprime.
* `bootstrap` porte **tous les outils** de la formation (Docker, kubectl, Helm, Terraform, Ansible, Trivy, Cosign, `micro`) et le dépôt de la formation dans `~/formation` (raccourci `~/labs/`).
* L'**usine partagée** du formateur (GitLab, registre d'images, GitLab Runner) sert à toute la session ; Git et Docker s'authentifient auprès de GitLab par **jeton d'accès**, jamais par mot de passe dans un fichier.
* Les ressources AWS coûtent tant qu'elles tournent : **`cluster-stop --all`** chaque soir.

L'environnement est prêt, votre jeton aussi. L'Atelier 01 vous fait travailler comme l'équipe Padel365 : une **branche** par évolution, une **Merge Request** relue par un collègue, jamais de commit direct sur la branche principale.

---

## Critères de Validation (Checklist)

- [ ] Dans CloudShell, la commande de l'étape 2 s'est terminée par `==> Environnement prêt.`
- [ ] Dans le terminal `bootstrap`, `kubectl get nodes` affiche `k8s-control`, `k8s-worker-1` et `k8s-worker-2` à l'état `Ready`.
- [ ] Dans le terminal `bootstrap`, `terraform`, `helm` et `ansible` affichent leur version, et `echo $GITLAB_URL` affiche l'adresse de GitLab.
- [ ] Vous vous connectez à GitLab, le projet `padel365/padel365` s'ouvre, et votre jeton GitLab est créé et noté.

---

👉 Rendez-vous à l'[Atelier 01 : Workflow collaboratif avec Git](../01-Git-Workflow-Collaboratif/README.md).
