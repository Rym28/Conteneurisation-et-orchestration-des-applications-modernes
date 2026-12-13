# Atelier 09 : Migrer une application web vers des conteneurs (AWS Academy)

### Objectifs Pédagogiques :
* **Écrire** un Dockerfile pour une application jusque-là installée directement sur des machines virtuelles.
* **Construire** une image avec ce Dockerfile, puis **lancer** un conteneur à partir de cette image.
* **Administrer** ses conteneurs : lister, lire les journaux, entrer dedans, arrêter, supprimer.
* **Créer** un dépôt **Amazon ECR** (*Elastic Container Registry*), le registre d'images managé d'AWS.
* **Authentifier** le client Docker auprès d'Amazon ECR, puis **pousser** l'image dans ce dépôt.

> Programme MG918 : chapitre 4 « Service de conteneurisation » (Container as a Service dans le cloud : AWS ; registres managés) et chapitre 2 « Conteneurs » (Dockerfile, registres) · Objectifs « Comprendre les principes fondamentaux de la conteneurisation » et « Situer les acteurs majeurs et les usages actuels »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** le lab **Migrating a Web Application to Docker Containers** du cours **AWS Academy** où votre formateur vous a inscrit. Il fournit **son propre compte AWS** et ses machines : vous n'utilisez ni `bootstrap`, ni votre cluster, ni l'usine GitLab.
* **Navigateur :** un seul onglet AWS Academy, plus l'onglet de la console AWS ouvert par le lab.
* **Énoncé :** les consignes détaillées sont **dans le lab** (en anglais). Cette page vous dit comment le démarrer, ce qu'il faut relier aux Ateliers 03 à 05, et les questions à préparer pour le débriefing.
* **Durée :** le lab affiche sa durée estimée en tête de l'énoncé, et un minuteur de session : notez l'heure de fin.

</div>

---

## Contexte Métier

Un club partenaire de Padel365 fait tourner son application web **à l'ancienne** : elle est installée directement sur le système de **deux machines virtuelles EC2**. Chaque mise à jour se fait à la main, machine par machine, et personne n'ose plus toucher à la configuration.

Vous connaissez maintenant la solution : emballer l'application dans une **image**, la lancer en **conteneur**, et ranger l'image dans un **registre**. Cette fois, le registre n'est plus GitLab mais **Amazon ECR**, le registre managé du fournisseur : première brique d'une plateforme de conteneurs qu'on **consomme** au lieu de l'opérer.

```text
Avant                                    Après
EC2 n° 1 : appli installée à la main     Dockerfile ──► image ──► conteneur (docker run)
EC2 n° 2 : base de données                                 │
                                                           ▼
                                         docker push ──► Amazon ECR (registre managé)
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises au débriefing.
* Les commandes du lab sont les mêmes que celles des Ateliers 03 et 04 : `docker <commande> --help` donne toujours la syntaxe.

</div>

---

## Étape 0 : Démarrer le lab

**À faire :** ouvrez le lab dans AWS Academy et démarrez sa session.

1. Connectez-vous à **AWS Academy**, ouvrez le cours indiqué par votre formateur, puis **Modules**.
2. Ouvrez **Migrating a Web Application to Docker Containers**.
3. Cliquez sur **Start Lab** et attendez que le voyant à côté de **AWS** passe au **vert** (quelques minutes).
4. Cliquez sur **AWS** : la console AWS du lab s'ouvre dans un nouvel onglet.
5. Suivez les tâches de l'énoncé, dans l'ordre.

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Attention</strong></p>

* Le lab est **indépendant** de votre environnement de formation : son compte AWS, ses EC2 et ses identifiants disparaissent à la fin de la session.
* Ne collez dans le lab **aucun** jeton ni mot de passe de l'usine GitLab.
* Si la session expire avant la fin, **Start Lab** la relance ; selon le lab, les ressources déjà créées peuvent être conservées ou remises à zéro.

</div>

---

## Exercice 1 : Écrire le Dockerfile et construire l'image

Les premières tâches du lab font le travail de l'[Atelier 03](../03-Images-Docker/README.md) sur une autre application : repérer ce dont l'application a besoin pour tourner, l'écrire dans un **Dockerfile**, puis construire l'image avec `docker build`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Sur l'EC2 d'origine, qu'avait-on installé à la main que le Dockerfile installe maintenant ? Où cette liste était-elle écrite avant ?
2. L'image de départ (`FROM`) du lab porte-t-elle un tag précis ? Quel risque prend-on avec `latest` (Atelier 03) ?
3. Le Dockerfile du lab est-il multi-stage ? Que gagnerait-on à le faire ?

</div>

---

## Exercice 2 : Lancer et administrer les conteneurs

Les tâches suivantes lancent l'application en conteneur, puis la font fonctionner avec sa base de données : c'est le travail de l'[Atelier 04](../04-Reseau-Stockage-Compose/README.md). Retrouvez les gestes connus : `docker run -d -p`, `docker ps`, `docker logs`, `docker exec`, `docker stop`, `docker rm`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans `-p A:B` de la commande `docker run` du lab, quel nombre est le port de la machine, lequel est le port du conteneur ?
2. Comment le conteneur de l'application trouve-t-il sa base de données ? Est-ce un nom de service, comme `db` dans Compose, ou une adresse ?
3. Où vivent les données une fois l'application migrée ? Que se passe-t-il si vous supprimez le conteneur de l'application ? Et celui de la base, s'il y en a un ?

</div>

---

## Exercice 3 : Publier l'image dans Amazon ECR

Les dernières tâches créent un **dépôt ECR**, authentifient Docker auprès de lui, puis poussent l'image : c'est le geste de l'[Atelier 03](../03-Images-Docker/README.md) (exercice 4) et de la CI de l'[Atelier 05](../05-CI-GitLab-Jenkins/1-GitLab-CI/README.md), avec un autre registre.

| Geste | Usine de la formation (Ateliers 03 et 05) | AWS (ce lab) |
| :--- | :--- | :--- |
| Le registre | registre GitLab, `$REGISTRE` | un dépôt ECR, `<compte>.dkr.ecr.<région>.amazonaws.com/<dépôt>` |
| S'authentifier | `docker login $REGISTRE` avec votre jeton GitLab | `aws ecr get-login-password` passé à `docker login` : un mot de passe temporaire tiré des droits IAM |
| Nommer l'image | `docker tag` avec le nom complet du registre | `docker tag` avec l'adresse du dépôt ECR |
| Publier | `docker push` | `docker push` |

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Le mot de passe donné par `aws ecr get-login-password` est temporaire. Pourquoi est-ce plus sûr qu'un jeton personnel écrit dans un fichier ?
2. Qui donne le droit de pousser dans ECR : un compte utilisateur du registre, comme dans GitLab, ou autre chose ?
3. Dans la console ECR, quelles informations voyez-vous pour l'image poussée (tag, digest, taille, date) ? Lesquelles retrouviez-vous déjà dans GitLab ?

</div>

---

## Exercice 4 : Et ensuite ? Vers le CaaS

L'image est dans un registre managé. Il reste à la faire tourner **sans gérer de machines**.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Citez un service d'AWS capable de lancer cette image sans que vous gériez de serveur (revoyez la diapositive « Container as a Service dans le cloud »).
2. Pour cette application, que préférez-vous : la garder sur l'EC2 en conteneur, la faire tourner sur votre cluster Kubernetes, ou la confier à un service CaaS ? Donnez deux critères (taille de l'équipe, profil de charge, coût, souveraineté…).

</div>

**À faire :** terminez la session : cliquez sur **End Lab** dans AWS Academy.

---

## À retenir

* Migrer une application « installée à la main » vers des conteneurs commence par **écrire ses dépendances** dans un Dockerfile : la configuration de la machine devient du code versionnable.
* Les gestes Docker sont les mêmes partout : `build`, `run`, `ps`, `logs`, `exec`, `tag`, `push`.
* **Amazon ECR** est un registre d'images **managé** : l'accès passe par les droits **IAM** et un mot de passe **temporaire**, plus par un compte du registre.
* Une fois l'image dans un registre du fournisseur, la faire tourner sans serveur (CaaS) n'est qu'un pas de plus : c'est la question du module 4, opérer ou consommer.

Vous avez parcouru toute la chaîne : VM, conteneur, image, CI, orchestrateur, paquet, registre managé.

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : un service de conteneurs managé</strong></summary>

Votre formateur peut vous ouvrir l'atelier AWS Academy **Running Containers on a Managed Service** : il fait tourner des conteneurs sur un service managé d'AWS, la suite logique de ce lab.

</details>

---

## Critères de Validation (Checklist)

- [ ] Votre Dockerfile construit l'image sans erreur (`docker build`), et `docker images` la montre.
- [ ] L'application répond dans le navigateur depuis son conteneur.
- [ ] Vous avez utilisé `docker ps`, `docker logs` et `docker exec` sur vos conteneurs.
- [ ] Le dépôt ECR existe, et l'image poussée y apparaît avec son tag.
- [ ] Vous avez répondu aux questions des quatre exercices, et la session du lab est terminée (**End Lab**).

---

🏁 C'est le dernier atelier du parcours.
