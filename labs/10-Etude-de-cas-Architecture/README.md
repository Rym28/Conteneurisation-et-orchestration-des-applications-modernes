# Atelier 10 : Étude de cas, choisir et justifier une architecture

### Objectifs Pédagogiques :
* **Analyser** les besoins métiers et les contraintes d'une application : charge, équipe, données, existant.
* **Choisir** un modèle d'hébergement (VM, Kubernetes auto-géré, Kubernetes managé, CaaS, serverless) avec des **critères explicites**.
* **Évaluer** l'impact d'un découpage en microservices, sur le plan technique **et** organisationnel.
* **Défendre** une décision d'architecture devant le groupe, et **l'enregistrer** sous forme d'ADR (*Architecture Decision Record*) dans GitLab.

> Programme MG918 : chapitre 4 « Service de conteneurisation » (CaaS cloud et on-premise ; offres Kubernetes on-premise : VMware, Rancher, OpenShift ; évolution vers le serverless) et synthèse des chapitres 1 à 4 · Objectifs « Évaluer les bénéfices et les impacts des architectures microservices » et « Situer les acteurs majeurs et les usages actuels »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Travail en groupe** de 3 ou 4 personnes ; le formateur attribue un cas à chaque groupe.
* **Supports :** les diapositives du module 4 (spectre des offres, CaaS cloud, Kubernetes on-premise, grille de choix, legacy) et vos mesures des Ateliers 06 à 09.
* **Livrable :** un fichier `adr/<groupe>.md` dans le projet GitLab `padel365/padel365`, déposé par une *merge request*, puis une restitution orale de 5 minutes.
* **Terminal `bootstrap`** pour la partie GitLab ; le reste se fait à l'écrit.

</div>

---

## Contexte Métier

Vous avez manipulé chaque étage : la VM, le conteneur, l'image construite par la CI, l'orchestrateur, le paquet Helm, le CaaS. Le comité d'architecture de votre entreprise ne vous demande pas de savoir taper `kubectl` : il vous demande **quoi choisir, pourquoi, et à quel coût**.

Une bonne décision d'architecture :

* part du **besoin** (charge, disponibilité, données), pas de l'outil à la mode ;
* tient compte de **l'équipe** qui va l'opérer ;
* compare au moins **deux options**, avec leurs inconvénients ;
* est **écrite**, datée, et révisable quand le contexte change.

---

## Exercice 1 : Analyser le cas

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Les mêmes technologies conviennent ou non selon trois facteurs : la **forme de la charge**, la **taille de l'équipe**, les **contraintes** (données, existant, budget).

</div>

**À faire :** lisez **votre** cas, puis remplissez, au brouillon, la fiche d'analyse ci-dessous.

<details class="example" markdown>
<summary><strong>Cas A : Padel365 Tournois (start-up, 5 personnes)</strong></summary>

* Padel365 lance un service d'**inscription aux tournois** : quasiment aucun trafic en semaine, des pics très forts le vendredi soir (ouverture des inscriptions) et pendant les tournois.
* L'équipe compte **5 développeurs**, aucun administrateur système. Le budget d'infrastructure est serré ; les investisseurs veulent une mise en production **sous un mois**.
* Données : nom, courriel et classement des joueurs (données personnelles, hébergement dans l'Union européenne).
* Existant : l'API Padel365 actuelle (Spring Boot, PostgreSQL), déjà conteneurisée et construite par la CI.

</details>

<details class="example" markdown>
<summary><strong>Cas B : Mutuelle régionale (DSI de 60 personnes)</strong></summary>

* Une mutuelle modernise son **espace adhérent** : 25 services prévus, trafic régulier en journée, disponibilité exigée 99,9 %.
* La DSI exploite un datacenter **VMware** depuis 12 ans ; la hausse des licences inquiète la direction. Une équipe d'infrastructure de 8 personnes existe.
* Données de **santé** : hébergement certifié HDS obligatoire.
* Existant : un **progiciel de gestion des contrats** sur VM Windows, qui ne sera pas réécrit, et un ordonnanceur de traitements de nuit.

</details>

<details class="example" markdown>
<summary><strong>Cas C : Industriel, 40 usines (groupe international)</strong></summary>

* Un industriel veut déployer la **même application de supervision des machines** dans 40 usines, sur de petits serveurs installés en atelier, avec une connexion Internet parfois coupée.
* Une équipe centrale de 12 personnes gère le cloud du groupe (Azure) ; personne sur place dans les usines.
* Les mesures des machines restent **dans l'usine** ; seuls des indicateurs agrégés remontent au siège.
* Existant : un logiciel de pilotage industriel sur une VM par usine, intouchable.

</details>

**Fiche d'analyse (à remplir) :**

| Question | Votre réponse |
| :--- | :--- |
| Forme de la charge : constante, en pics, quasi nulle la nuit ? | |
| Disponibilité exigée, et coût d'une coupure | |
| Taille et compétences de l'équipe qui **opérera** la plateforme | |
| Contraintes sur les données : localisation, certification, souveraineté | |
| Existant à intégrer : VM, progiciel, mainframe, réseau | |
| Nombre de services prévus, et nombre d'équipes qui les développent | |
| Ce qui coûte le plus cher ici : l'infrastructure, les licences, ou le temps humain ? | |

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Parmi les 12 facteurs (Atelier 01), lesquels sont indispensables pour que votre application change un jour de plateforme sans réécriture ?
2. Un découpage en **microservices** est-il justifié ici ? Combien d'équipes, combien de déploiements indépendants par semaine ? (Rappel : un microservice a un coût d'exploitation, de supervision et de réseau.)

</div>

---

## Exercice 2 : Comparer deux options

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Une décision sans alternative n'est pas une décision : on compare au moins **deux** options, avec leurs **inconvénients**.
* Les ateliers vous ont donné des **mesures réelles** : utilisez-les comme arguments.

</div>

**À faire :** remplissez d'abord la **carte des acteurs** : pour chaque catégorie, l'offre qui conviendrait à votre cas, et celle que vous écartez avec une raison.

| Catégorie | Exemples du marché | Retenue pour votre cas | Écartée, et pourquoi |
| :--- | :--- | :--- | :--- |
| Kubernetes managé | Amazon EKS, Azure AKS, Google GKE | | |
| CaaS cloud | Cloud Run, Azure Container Apps, AWS ECS sur Fargate | | |
| Kubernetes on-premise | Red Hat OpenShift, SUSE Rancher, VMware VKS | | |
| CaaS on-premise | Knative, OpenFaaS | | |
| Serverless de fonctions | AWS Lambda, Azure Functions, Cloud Run functions | | |
| CI et registre | GitLab CI, GitHub Actions, Jenkins ; Harbor, ECR | | |

**À faire :** retenez ensuite **deux** options parmi le spectre du module 4 (VM + Docker, Kubernetes auto-géré, Kubernetes managé EKS / AKS / GKE, Kubernetes on-premise OpenShift / Rancher / VKS, CaaS Cloud Run / Container Apps / ECS Fargate, Knative on-premise, serverless de fonctions), puis notez-les de 1 (mauvais) à 3 (bon) sur chaque critère.

| Critère | Option 1 : … | Option 2 : … |
| :--- | :---: | :---: |
| Adéquation à la forme de la charge | | |
| Exploitation : charge de travail pour **votre** équipe | | |
| Contraintes de données respectées | | |
| Intégration de l'existant | | |
| Portabilité, dépendance au fournisseur | | |
| Délai de mise en production | | |
| Coût total : infrastructure + licences + temps humain | | |
| Impact sur l'organisation : équipes, compétences, astreintes | | |
| **Total** | | |

<details class="tip" markdown>
<summary><strong>Indice : vos mesures des ateliers comme arguments</strong></summary>

* Atelier 01 : temps de démarrage d'une VM comparé à celui d'un conteneur.
* Atelier 06 : retour arrière en quelques secondes, réparation automatique, pods `Pending` quand la capacité manque.
* Atelier 08 : un même chart pour `dev` et `prod`.
* Atelier 09 : démarrage à froid de nginx comparé à celui d'une API Java, scale-to-zero, trafic 90/10.
* Atelier 02 : un environnement recréé à l'identique par OpenTofu et Ansible.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelle option l'emporte ? Le résultat change-t-il si l'équipe double, ou si le trafic devient constant ?
2. Où va la **base de données** dans chaque option ? (Conteneur, service managé, serveur existant.)
3. Pour l'existant (VM, progiciel, logiciel industriel) : relocaliser, étrangler, faire cohabiter ou connecter sans migrer ?

</div>

---

## Exercice 3 : Écrire et déposer la décision (ADR)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un **ADR** fixe une décision d'architecture, son contexte et ses conséquences, dans le dépôt, à côté du code : il se relit, se discute en *merge request* et se remplace par un nouvel ADR.

</div>

**À faire :** un seul membre du groupe crée une branche, rédige l'ADR à partir du modèle, puis le pousse. Remplacez `<groupe>` par le nom de votre groupe (`groupe-a`, `groupe-b`…).

**Terminal `bootstrap`**

```bash
# Branche de l'étude de cas à partir de main
cd ~/padel365 && git stash -u -q; git switch main && git pull -q
# Votre identité dans les commits (déjà faite si vous avez suivi l'Atelier 05)
git config user.name "<Prénom Nom>"; git config user.email "<prenom>@padel365.local"
git switch -c etude/<groupe>
# Modèle d'ADR à compléter
mkdir -p adr && cat > adr/<groupe>.md <<'EOF'
# ADR : hébergement de <nom de l'application>

* Statut : proposé
* Date : <AAAA-MM-JJ>
* Auteurs : <prénoms>

## Contexte
<!-- 4 à 6 lignes : besoin métier, forme de la charge, équipe, contraintes de données, existant -->

## Options étudiées
1. <option 1> : avantages / inconvénients
2. <option 2> : avantages / inconvénients

## Décision
<!-- L'option retenue, en une phrase, et les 3 critères qui ont fait la différence -->

## Architecture cible
<!-- Schéma texte : utilisateurs -> entrée -> services -> données -> existant -->

## Conséquences
<!-- Ce qui devient plus simple, ce qui devient plus difficile, les risques et leur parade -->

## Quand réviser cette décision ?
<!-- Le signal qui doit faire rouvrir le dossier : trafic, taille d'équipe, coût, fin d'un contrat... -->
EOF
nano adr/<groupe>.md
```

**À faire :** enregistrez l'ADR, poussez la branche, puis ouvrez une *merge request* vers `main` dans GitLab et ajoutez un autre groupe comme relecteur.

<details class="tip" markdown>
<summary><strong>Indice : enregistrer et pousser</strong></summary>

`git add`, `git commit -m "docs(adr): hébergement du cas <lettre>"`, puis `git push -u origin etude/<groupe>`. GitLab affiche dans la réponse le lien de création de la *merge request*.

</details>

Dans le formulaire **New merge request**, vérifiez la ligne `From etude/<groupe> into main` (sinon **Change branches**), donnez un titre, puis choisissez le relecteur dans le champ **Reviewer**.

![Formulaire New merge request de GitLab : From etude/groupe-a into main, titre, description et champ Reviewer](img/atelier10-gitlab-nouvelle-mr.png)

Pour commenter la *merge request* d'un autre groupe : onglet **Changes**, survolez une ligne de l'ADR, cliquez sur l'icône de commentaire, rédigez votre question, puis **Add comment now**. (Capture issue d'un autre atelier : seul le contenu commenté diffère.)

![Commentaire sur une ligne d'une merge request : zone de saisie et bouton Add comment now encadré](img/atelier10-gitlab-commentaire.png)

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Relisez la *merge request* d'un autre groupe : posez **une** question en commentaire sur un point faible de sa décision.
2. Qui, dans votre entreprise, devrait approuver une telle décision ? Où la rangeriez-vous aujourd'hui ?

</div>

---

## Exercice 4 : Restitution

**À faire :** en 5 minutes par groupe, présentez au comité (le reste de la salle) :

1. le cas, en une phrase ;
2. les deux options et la grille de notation ;
3. la décision, l'architecture cible et le traitement de l'existant ;
4. le signal qui ferait réviser la décision.

Le comité pose **deux questions** à chaque groupe, puis vote : décision **acceptée**, **acceptée sous réserve** ou **à retravailler**.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Deux groupes ont-ils choisi des plateformes différentes pour des cas proches ? Qu'est-ce qui l'explique ?
2. Quelle décision de votre propre organisation (tour de table du premier jour) pourriez-vous rédiger en ADR la semaine prochaine ?

</div>

**À faire :** pensez à l'environnement AWS : arrêtez vos machines ce soir ou, en fin de formation, supprimez-les ([Atelier 00](../00-Installation-Cluster-CloudShell/README.md)).

---

## À retenir

* Le choix d'une plateforme part du **besoin métier** et de l'**équipe qui l'opère**, pas de l'outil.
* Le **conteneur** est l'unité commune : une image OCI construite par la CI circule de la VM au serverless ; seul l'hébergement change.
* Comparer **au moins deux options**, sur des critères explicites, **coût total** compris : infrastructure, licences et temps humain.
* Les **microservices** se justifient par l'organisation (équipes, rythme de livraison), pas par la mode : chaque service a un coût d'exploitation.
* Une décision d'architecture s'**écrit** (ADR), se **relit** comme du code et se **révise** quand le contexte change.

Fin des ateliers. Votre dépôt de formation et Padel365 restent à votre disposition pour rejouer chaque atelier.

---

## Critères de Validation (Checklist)

- [ ] La fiche d'analyse de votre cas est remplie, existant et données compris.
- [ ] La grille compare deux options, avec au moins un inconvénient chiffré ou mesuré pour chacune.
- [ ] L'ADR `adr/<groupe>.md` est poussé sur `etude/<groupe>`, avec une *merge request* ouverte vers `main`.
- [ ] Vous avez commenté la *merge request* d'un autre groupe.
- [ ] La décision a été présentée et votée par le comité.
