# Fiche formateur — Atelier 00 : environnement et usine

> Confidentiel. À préparer **avant** la session, dans le Learner Lab du formateur.

**Usine déjà installée ? Pour la relancer ou l'arrêter : [LAB00-FORMATEUR.md](LAB00-FORMATEUR.md).**

## Ce que crée `usine/`

Deux instances `t3.large` (maximum du Learner Lab) : `usine-gitlab` (GitLab CE et registre) et `usine-ci` (Jenkins, SonarQube, Caddy), avec adresses fixes, noms `sslip.io` et certificats publics Let's Encrypt.

## Mise en place

```bash
cd corrections/00-Environnement-et-Usine/usine
# Télécharge les providers
tofu init
# Affiche ce qui sera créé
tofu plan -var cidr_admin=<votre IP>/32 -var 'stagiaires=["lea","hugo"]'
# Crée l'usine
tofu apply -var cidr_admin=<votre IP>/32 -var 'stagiaires=["lea","hugo"]'
# Adresses à donner aux stagiaires
tofu output urls
```

1. **Dépôts** : `python construire-depots.py` construit `padel365.bundle` (`main` et les sept branches `pratique-*-depart`) et `gitops.bundle`.
2. **GitLab** : copier `preparer-gitlab.sh`, `stagiaires.txt` et les deux bundles sur `usine-gitlab` (`scp`), puis lancer `bash preparer-gitlab.sh stagiaires.txt`. Il crée les projets `padel365/padel365` et `padel365/gitops`, les comptes, pousse les dépôts, **puis** protège les branches. Relançable pour ajouter des stagiaires.
3. Récupérer `comptes-gitlab.csv` hors du dépôt, distribuer, puis supprimer les deux copies.
4. **SonarQube** : créer un jeton, le mettre dans `SONAR_TOKEN` du `.env` de `usine-ci`, puis `docker compose up -d`. Créer les comptes des stagiaires.
5. **Jenkins** : ajouter les credentials `registry`, `gitops`, `cosign-key`, `cosign-pass` (la configuration par le code ne crée que `sonar-token`).
6. **Images** : publier `api` et `web` en 1.4.0 et 1.4.1.

Distribuer ensuite à chaque stagiaire son identifiant, ses mots de passe et le nom de son binôme ; la [fiche d'accès](fiche-acces-stagiaire.md) reste un secours papier.

## Publier les adresses pour les stagiaires

Les stagiaires téléchargent les adresses depuis GitHub (`usine.env`, Atelier 00, exercice 4). À refaire seulement si les Elastic IP changent (usine détruite puis recréée) : un simple arrêt les conserve. Le dépôt est public, donc les adresses aussi.

```bash
# Depuis corrections/00-Environnement-et-Usine/usine, sous Bash (pas PowerShell, qui ajouterait un BOM)
tofu output -raw usine_env > ../../../labs/00-Installation-Cluster-CloudShell/usine.env
# Enregistre et publie le fichier
git add ../../../labs/00-Installation-Cluster-CloudShell/usine.env
git commit -m "chore(lab00): publier les adresses de l'usine"
git push
```

## Où trouver les adresses et les mots de passe

À lancer dans `corrections/00-Environnement-et-Usine/usine`, **là où le `tofu apply` a été fait** (l'état `terraform.tfstate` s'y trouve).

| Ce que vous cherchez | Où le trouver |
| :--- | :--- |
| Les quatre adresses | `tofu output urls` |
| Les mêmes adresses, si l'état est perdu | Console AWS → EC2 → *Elastic IPs* → `usine-gitlab` et `usine-ci`. L'IP `3.91.10.20` donne `gitlab.3-91-10-20.sslip.io` ; `gitlab` et `registry` sont sur `usine-gitlab`, `jenkins` et `sonar` sur `usine-ci` |
| Le compte `root` de GitLab | `tofu output -raw mot_de_passe_root_gitlab` |
| Le compte `admin` de Jenkins | `tofu output -raw mot_de_passe_admin_jenkins` |
| Les comptes Jenkins des stagiaires | `tofu output -json comptes_jenkins` |
| Les comptes GitLab des stagiaires | fichier `comptes-gitlab.csv`, sur `usine-gitlab`, dans le dossier où `preparer-gitlab.sh` a été lancé |
| Le compte `admin` de SonarQube | `tofu output -raw mot_de_passe_admin_sonarqube` (changé au premier démarrage, avant l'ouverture sur Internet) |
| Les comptes SonarQube des stagiaires | à créer : *Administration → Security → Users → Create User* |
| La connexion SSH aux deux machines | `tofu output ssh` (clé `labsuser.pem` du Learner Lab, *AWS Details*) |

```bash
# Affiche les adresses
tofu output urls
# Affiche l'identifiant et le mot de passe Jenkins de chaque stagiaire
tofu output -json comptes_jenkins
# Sur usine-gitlab : affiche l'identifiant et le mot de passe GitLab de chaque stagiaire
cat comptes-gitlab.csv
```

Utiliser la **même liste d'identifiants** dans `stagiaires.txt`, dans la variable `stagiaires` et dans SonarQube : un seul identifiant, trois mots de passe.

L'état OpenTofu contient les mots de passe générés (GitLab `root`, Jenkins) en clair : ne jamais le versionner ni le partager.

## Décisions à valider

* Usine partagée plutôt qu'une par stagiaire (revue en binôme, taille maximale des instances).
* L'ancien dépôt Kubernetes est **déplacé** dans `~/cluster-k8s`, pas supprimé : il contient l'état Terraform du cluster, sans lequel `cluster-destroy` ne peut plus rien supprimer.
* Le script `outils-devops.sh` est téléchargé depuis GitHub (branche `main`) : il doit y être poussé, à jour, avant la session.

## Risques connus

* Jenkins : tout utilisateur connecté a tous les droits et les builds accèdent au Docker de la machine. Acceptable pour une usine jetable de formation, jamais ailleurs.
* La session du Learner Lab dure 4 h : relancer **Start Lab** pendant la pause, sinon l'usine s'arrête pour toute la salle.
* Le dépôt GitHub de la formation est le dépôt cloné par les stagiaires : si `corrections/` y est poussé, ils lisent les corrigés.

## État des tests

Déployée le 2 décembre 2026 sur AWS Academy (avec Terraform) : quatre services en HTTPS, comptes Jenkins `lea` et `hugo`, mot de passe SonarQube changé. Comptes GitLab `lea` et `hugo`, dépôts et protection vérifiés avec `lea` (clone, push d'une branche, refus sur `pratique-2.1-depart`, dépôt GitOps, droits du registre). **Restent à jouer** : jeton et comptes SonarQube, credentials Jenkins, images, pipeline complet.
