# Atelier 05, partie 1 : La CI construit et publie l'image (GitLab CI)

### Objectifs Pédagogiques :
* **Comparer** deux définitions de pipeline (GitLab CI et Jenkins) et en **dégager** les concepts communs : déclencheur, étapes, exécuteur, secrets, artefacts.
* **Écrire** un pipeline GitLab CI qui teste l'API, puis construit et publie son image **taguée par le commit**.
* **Tracer** une image du registre jusqu'au commit qui l'a produite.
* **Constater** qu'un test en échec **bloque** la publication de l'image.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../../00-Installation-Cluster-CloudShell/README.md), et l'usine du formateur : GitLab, son registre et un **GitLab Runner** partagé qui exécute les pipelines de toute la salle.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab.
* **Branche de départ :** `main`. Vous créez votre branche `ci/<prenom>` : `main` est protégée, personne n'y pousse directement.
* **Patience :** le runner est partagé ; si la salle pousse en même temps, votre pipeline peut attendre son tour (`pending`) une à deux minutes.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**. Il précise aussi le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365/infra$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

À l'Atelier 04, Padel365 se lance en une commande. Mais qui construit les images qui partent en recette ? Aujourd'hui, Léa, sur son poste, quand elle y pense, parfois sans lancer les tests. Personne ne sait de quel commit vient l'image qui tourne.

L'équipe veut que **chaque commit** soit testé, puis transformé en une image **unique**, rangée dans le registre sous le nom de son commit. L'image devient l'artefact idéal : construite une fois, promue telle quelle de la recette à la production.

```text
git push ──► GitLab ──► pipeline ──► runner ── tests (Maven) ──► image api:<commit> ──► registre
                         .gitlab-ci.yml       (usine-ci)          échec = pas d'image
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses.
* **C'est vous qui écrivez** le pipeline : un tableau dit ce qu'il faut obtenir, les **indices** (repliés) aident par paliers, et la **réponse complète** est repliée en dernier : ouvrez-la si vous bloquez plus de 5 minutes.
* **Toutes les commandes sont données** : copiez-les dans le terminal (`Ctrl+Maj+V` pour coller).
* Remplacez `<prenom>` par votre identifiant GitLab, en minuscules.
* Pour modifier un fichier sur `bootstrap` : `micro fichier`, `Ctrl+S` pour enregistrer, `Ctrl+Q` pour quitter.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, mettez Padel365 à jour et créez votre branche de travail à partir de `main`.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare le terminal pour cet atelier (Padel365 à jour, sur main)
atelier 05-1
# Crée votre branche de travail et s'y place
git switch -c ci/<prenom>
# Votre nom dans les commits
git config user.name "<Prénom Nom>"
# Votre adresse dans les commits
git config user.email "<prenom>@padel365.local"
```

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 05-1</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Elle place le dépôt sur la branche de départ `main`, à jour.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

---

## Exercice 1 : Lire deux pipelines (5 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Jenkins et GitLab CI font le même travail, avec les mêmes notions : des **étapes**, un **endroit où elles s'exécutent**, des **identifiants** pour le registre, un **tag** pour l'image.
* Le pipeline est du **code**, versionné avec l'application.

</div>

Voici le **même pipeline** écrit pour les deux outils : tester l'API, puis construire et publier son image. Lisez-les en parallèle, à l'aide des commentaires.

**Jenkins** (extrait simplifié du `Jenkinsfile` de l'équipe) :

```groovy
pipeline {
  agent { label 'docker' }                      // OÙ : sur un agent Jenkins
  environment {
    TAG = "${env.GIT_COMMIT.take(8)}"           // TAG : les 8 premiers caractères du commit
  }
  stages {
    stage('Tests') {                            // ÉTAPE 1 : les tests
      steps { dir('api') { sh 'mvn -B verify' } }
    }
    stage('Image') {                            // ÉTAPE 2 : l'image
      steps {
        // IDENTIFIANTS : rangés dans Jenkins sous le nom « registry »
        withCredentials([usernamePassword(credentialsId: 'registry',
                         usernameVariable: 'U', passwordVariable: 'P')]) {
          sh 'echo $P | docker login $REGISTRY_HOST -u $U --password-stdin'
          sh 'docker build -t $REGISTRY/api:$TAG api/'
          sh 'docker push $REGISTRY/api:$TAG'
        }
      }
    }
  }
}
```

**GitLab CI** (ce que vous allez écrire à l'exercice 2, dans `.gitlab-ci.yml`) :

```yaml
stages: [test, image]                    # les étapes, dans l'ordre

tests:                                   # ÉTAPE 1 : les tests
  stage: test
  image: maven:3.9-eclipse-temurin-21    # OÙ : dans un conteneur lancé par le runner
  script:
    - cd api
    - mvn -B verify

image-api:                               # ÉTAPE 2 : l'image
  stage: image
  image: docker:27-cli
  script:
    # IDENTIFIANTS : fournis par GitLab à chaque job, rien à ranger
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
    # TAG : le SHA court du commit, fourni par GitLab
    - docker build -t $CI_REGISTRY_IMAGE/api:$CI_COMMIT_SHORT_SHA api/
    - docker push $CI_REGISTRY_IMAGE/api:$CI_COMMIT_SHORT_SHA
```

| Notion | Jenkins | GitLab CI |
| :--- | :--- | :--- |
| Fichier | `Jenkinsfile` | `.gitlab-ci.yml` |
| Une étape | `stage('Tests') { … }` | un job (`tests:`) rattaché à un `stage` |
| Où s'exécute le travail | un agent Jenkins (`agent`) | un conteneur lancé par le runner (`image:`) |
| Identifiants du registre | rangés dans Jenkins, lus par `withCredentials` | fournis par GitLab : `$CI_REGISTRY_USER`, `$CI_REGISTRY_PASSWORD` |
| Tag de l'image | `TAG`, tiré de `GIT_COMMIT` | `$CI_COMMIT_SHORT_SHA` |

Le vrai `Jenkinsfile` du dépôt contient d'autres étapes (qualité, scan, signature, déploiement). Pour les voir, si vous êtes curieux : `grep -n "stage('" Jenkinsfile`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans les deux pipelines, quelle étape passe **avant** l'image ? Pourquoi cet ordre ?
2. Les deux nomment l'image d'après le **commit**. Quel avantage par rapport à `latest` ?
3. Pour se connecter au registre, que faut-il préparer dans Jenkins ? Et dans GitLab ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

1. Les **tests**. Inutile de fabriquer et de publier une image si le code ne passe pas les tests : vous le vérifierez à l'exercice 4.
2. Chaque image est **unique** et on sait **de quel code** elle vient. `latest` est écrasé à chaque fois : on ne sait plus ce qui tourne, ni à quoi revenir.
3. Dans Jenkins, un administrateur doit d'abord **ranger** les identifiants (le *credential* `registry`). Dans GitLab, **rien** : GitLab fournit à chaque job des identifiants temporaires.

</details>

---

## Exercice 2 : Écrire le pipeline de Padel365

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un pipeline enchaîne des **stages** ; les jobs d'un stage ne démarrent que si le stage précédent a réussi.
* GitLab fournit au job des **variables prédéfinies** (registre, identifiants temporaires, commit) : aucun secret n'est écrit dans le fichier.

</div>

### Étape 1 : Compléter `.gitlab-ci.yml`

**À faire :** créez `.gitlab-ci.yml` à la racine du dépôt (`micro .gitlab-ci.yml`), collez-y le squelette ci-dessous, puis remplacez les **6** `???`, numérotés de ① à ⑥ en fin de ligne.

!!! tip "Toutes les réponses sont déjà sous vos yeux"
    Ce fichier est l'extrait GitLab de l'**exercice 1**, avec quelques lignes de plus, déjà écrites (cache, rapport de tests). Gardez l'exercice 1 ouvert à côté : chaque `???` s'y trouve. Le cours l'explique ligne à ligne aux diapositives **102 à 104** (« GitLab CI, pas à pas »), et le compare à GitHub Actions et Jenkins à la diapositive **98**.

```yaml
# Pipeline Padel365 : tester l'API, puis construire et publier son image
stages: [???, ???]                    # ① les deux stages, dans l'ordre

variables:
  IMAGE_API: $CI_REGISTRY_IMAGE/api   # le nom de l'image dans le registre du projet
  # Le registre GitLab refuse les attestations ajoutées par défaut par Docker récent
  BUILDX_NO_DEFAULT_ATTESTATIONS: "1"

tests:
  stage: ???                          # ② le stage de ce job
  image: ???                          # ③ l'image qui contient Maven et Java 21
  variables:
    MAVEN_OPTS: "-Dmaven.repo.local=$CI_PROJECT_DIR/.m2"
  cache:                              # les bibliothèques Maven gardées d'un pipeline à l'autre
    key: maven
    paths: [.m2/]
  script:
    - cd api
    - mvn -B -q ???                   # ④ la phase Maven qui compile et lance les tests
  artifacts:                          # le rapport des tests, affiché dans GitLab
    when: always
    reports:
      junit: api/target/surefire-reports/TEST-*.xml

image-api:
  stage: ???                          # ⑤ le stage de ce job
  image: docker:27-cli
  script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
    - docker build --label org.opencontainers.image.revision=$CI_COMMIT_SHA -t ???:??? api/   # ⑥
    - docker push ???:???             # ⑥ le même nom complet que dans build
```

| N° | Ce qu'il faut écrire | Où le trouver dans l'exercice 1 (extrait GitLab) |
| :---: | :--- | :--- |
| ① | les deux noms de stage, dans l'ordre | la ligne `stages:` |
| ② | le stage des tests | `stage:` du job `tests` |
| ③ | l'image Maven + Java 21 | `image:` du job `tests` |
| ④ | la phase Maven | la commande `mvn -B …` |
| ⑤ | le stage de l'image | `stage:` du job `image-api` |
| ⑥ | nom de l'image `:` tag du commit, **4 fois le même texte** (2 dans `build`, 2 dans `push`) | la ligne `docker push` ; ici le nom de l'image est rangé dans `$IMAGE_API` |

Pour finir, vérifiez qu'il ne reste aucun `???` (aucune ligne affichée = terminé) :

```bash
# Affiche les lignes qui contiennent encore ???
grep -n "???" .gitlab-ci.yml
```

<details class="tip" markdown>
<summary><strong>Indice : ⑥, le nom complet de l'image</strong></summary>

Deux morceaux séparés par `:` : à gauche le nom de l'image, `$IMAGE_API` ; à droite le tag, la variable de GitLab qui donne le SHA court du commit, `$CI_COMMIT_SHORT_SHA`. Cela donne `$IMAGE_API:$CI_COMMIT_SHORT_SHA`, à l'identique dans `build` et dans `push`.

</details>

<details class="success" markdown>
<summary><strong>Réponse : <code>.gitlab-ci.yml</code> complet</strong></summary>

```yaml
# Pipeline Padel365 : tester l'API, puis construire et publier son image
stages: [test, image]

variables:
  IMAGE_API: $CI_REGISTRY_IMAGE/api
  # Le registre GitLab refuse les attestations ajoutées par défaut par Docker récent
  BUILDX_NO_DEFAULT_ATTESTATIONS: "1"

tests:
  stage: test
  image: maven:3.9-eclipse-temurin-21
  variables:
    MAVEN_OPTS: "-Dmaven.repo.local=$CI_PROJECT_DIR/.m2"
  cache:
    key: maven
    paths: [.m2/]
  script:
    - cd api
    - mvn -B -q verify
  artifacts:
    when: always
    reports:
      junit: api/target/surefire-reports/TEST-*.xml

image-api:
  stage: image
  image: docker:27-cli
  script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
    - docker build --label org.opencontainers.image.revision=$CI_COMMIT_SHA -t $IMAGE_API:$CI_COMMIT_SHORT_SHA api/
    - docker push $IMAGE_API:$CI_COMMIT_SHORT_SHA
```

</details>

### Étape 2 : Pousser et suivre le pipeline

**À faire :** vérifiez la syntaxe YAML, validez, puis poussez votre branche.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Vérifie que le fichier est du YAML valide (aucune sortie = valide)
python3 -c "import yaml,sys; yaml.safe_load(open('.gitlab-ci.yml'))"
# Ajoute le pipeline au prochain commit
git add .gitlab-ci.yml
# Enregistre le commit
git commit -m "ci: tester l'API et publier son image"
# Pousse votre branche : GitLab déclenche le pipeline
git push -u origin ci/<prenom>
```

**À faire :** dans GitLab, projet `padel365/padel365` → **Build** → **Pipelines**, filtrez sur votre branche et ouvrez votre pipeline. Suivez les deux jobs, puis ouvrez le journal de `image-api`.

![Pipeline réussi sur la branche ci/lea : le stage test (job tests) puis le stage image (job image-api), tous deux verts](img/atelier05-gitlab-pipeline-vert.png)

![Fin du journal du job image-api : couches déjà présentes dans le registre, digest de l'image taguée par le commit, Job succeeded](img/atelier05-gitlab-job-image.png)

<details class="tip" markdown>
<summary><strong>Indice : le pipeline échoue ou n'apparaît pas</strong></summary>

* **Aucun pipeline** : le fichier ne s'appelle pas exactement `.gitlab-ci.yml`, ou n'est pas à la racine. `git show --stat HEAD`.
* **`yaml invalid`** dans GitLab : une indentation est fausse ; **Build** → **Pipeline editor** montre la ligne en cause.
* **`tests` échoue** sur `Unknown lifecycle phase` : la phase Maven est mal écrite.
* **`image-api` : `invalid reference format`** : le nom d'image est incomplet (`$IMAGE_API:` sans tag, ou espace en trop).
* **`pending` longtemps** : le runner partagé traite les pipelines de la salle ; patientez.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de tests ont été exécutés ? Où GitLab les affiche-t-il (onglet **Tests** du pipeline) ?
2. Combien de temps a duré chaque job (colonne de droite du pipeline) ? Lequel est le plus long ?
3. Vous n'avez écrit aucun mot de passe dans le fichier. Qui fournit `CI_REGISTRY_USER` et `CI_REGISTRY_PASSWORD` au job ?

</div>

---

## Exercice 3 : Tracer l'image jusqu'au commit

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Chaque version qui tournera en production est **traçable** jusqu'à son commit, donc jusqu'à son code, sa revue et son pipeline.
* Aucune commande n'a été tapée sur un serveur : l'image est un produit de la CI.

</div>

**À faire :** retrouvez votre image dans le registre, téléchargez-la sur `bootstrap` et lisez l'étiquette posée par la CI.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# SHA court de votre dernier commit (8 caractères, comme GitLab)
git rev-parse --short=8 HEAD
# Le range dans la variable TAG (remplacez <sha> par la valeur affichée)
TAG=<sha>
# Connexion au registre : identifiant GitLab et jeton (rien n'est demandé si c'est déjà fait)
docker login $REGISTRE
# Télécharge l'image construite par la CI
docker pull $REGISTRE/padel365/padel365/api:$TAG
# L'étiquette OCI posée par la CI : le commit complet
docker inspect $REGISTRE/padel365/padel365/api:$TAG | grep revision
# Le commit complet, côté Git
git rev-parse HEAD
```

<details class="tip" markdown>
<summary><strong>Indice : <code>manifest unknown</code></strong></summary>

GitLab tronque `CI_COMMIT_SHORT_SHA` à 8 caractères. Vérifiez le tag exact dans **Deploy** → **Container Registry** → `api`.

</details>

![Registre GitLab, dépôt api : le tag bfaca882 publié par la CI, à côté des versions 1.4.0 et 1.4.1](img/atelier05-gitlab-registre-sha.png)

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Les deux commits affichés sont-ils identiques ? En cas d'incident en production, comment remonteriez-vous de l'image au code ?
2. Dans **Deploy** → **Container Registry** → `api`, combien de tags voyez-vous ? Que se passerait-il si personne n'en supprimait jamais ?

</div>

---

## Exercice 4 : Un test en échec bloque la livraison

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* L'intégration continue ne sert que si elle **arrête** ce qui est cassé : pas de test vert, pas d'image.

</div>

**À faire :** simulez une régression (un test attend désormais le mauvais vainqueur), poussez, et observez le pipeline.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le test « victoire en deux sets » (ligne 15) : remplacez Equipe.A par Equipe.B, puis Ctrl+S et Ctrl+Q ; il échouera
micro api/src/test/java/fr/padel365/match/ScoreTest.java
# Montre la modification
git diff --stat
# Valide la régression
git commit -am "test: régression volontaire"
# Pousse la régression sur GitLab
git push
```


![Pipeline en échec : onglet Tests, 13 tests dont 1 en échec dans le job tests](img/atelier05-gitlab-tests-rouge.png)
**À faire :** quand le pipeline est rouge, annulez la régression par un nouveau commit et poussez-le.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Crée un commit inverse du dernier : l'historique garde l'erreur et sa correction
git revert HEAD --no-edit
# Pousse la correction : le pipeline redevient vert
git push
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel job a échoué ? Le job `image-api` a-t-il été exécuté ? Une image a-t-elle été publiée pour ce commit ?
2. Où lisez-vous le nom du test en échec et la valeur attendue ?
3. D'après la slide « Organiser les équipes dev et infra » : qui écrit et maintient ce `.gitlab-ci.yml` ? Qui fournit le runner, le registre et les règles de rétention ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : scanner l'image dans le pipeline</strong></summary>

Ajoutez un stage `scan` après `image`, avec un job qui analyse l'image publiée et échoue sur une vulnérabilité critique :

```yaml
scan-api:
  stage: scan
  image: { name: aquasec/trivy:0.76.2, entrypoint: [""] }
  variables:
    TRIVY_USERNAME: $CI_REGISTRY_USER
    TRIVY_PASSWORD: $CI_REGISTRY_PASSWORD
  script:
    - trivy image --exit-code 1 --severity CRITICAL --ignore-unfixed $IMAGE_API:$CI_COMMIT_SHORT_SHA
```

N'oubliez pas d'ajouter `scan` à la liste `stages`.

</details>

---

## À retenir

* Jenkins, GitLab CI et GitHub Actions partagent les mêmes concepts : déclencheur, étapes, exécuteur, secrets, artefacts. Le pipeline est du **code**, versionné avec l'application.
* Le conteneur est l'**artefact idéal** du CI/CD : construit une fois par la CI, tagué par le **commit**, promu tel quel partout.
* Les identifiants du registre sont fournis au job par la plateforme, temporaires : **aucun secret** dans le fichier.
* Un test en échec **arrête** le pipeline : pas d'image, donc rien à déployer.
* Le pipeline devient un **contrat** entre équipes : le produit écrit le pipeline et le Dockerfile, la plateforme fournit les runners, le registre et ses règles.

Fin du jour 1 : Padel365 est conteneurisée et livrée par la CI. Samedi, elle passe à la télévision : dix fois plus de visiteurs, et un seul hôte Docker ne tiendra pas. L'Atelier 06 la déploie sur un **cluster Kubernetes**.

---

## Critères de Validation (Checklist)

- [ ] Vous savez dire, pour Jenkins et pour GitLab CI, dans quel ordre passent les étapes et d'où viennent les identifiants du registre.
- [ ] Le premier pipeline de `ci/<prenom>` est vert, avec ses tests dans l'onglet **Tests**.
- [ ] L'image `api:<SHA court>` est dans le Container Registry, et son étiquette `org.opencontainers.image.revision` est égale à `git rev-parse HEAD`.
- [ ] Le pipeline de la régression est rouge sur `tests`, sans exécution de `image-api` ; celui du `revert` est de nouveau vert.

---

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Pour aller plus loin (facultatif)</strong></p>

Si le formateur a mis Jenkins en service, la [partie 2 (facultative)](../2-Jenkins/README.md) vous fait écrire le même pipeline pour **Jenkins**, puis comparer les deux outils.

</div>

👉 Rendez-vous à l'[Atelier 06, partie 1 : Kubernetes déploie, répare et met à l'échelle](../../06-Kubernetes-Deployer-Reparer/1-Deployer-Reparer/README.md).
