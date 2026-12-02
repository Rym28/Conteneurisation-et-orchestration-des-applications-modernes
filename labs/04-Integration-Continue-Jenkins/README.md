# Atelier 04 : Intégration continue avec Jenkins et Pipeline as Code

### Objectifs Pédagogiques :
* **Écrire** un pipeline Jenkins déclaratif (`Jenkinsfile`) versionné avec le code, et **le faire évoluer** étape par étape.
* **Déclencher** automatiquement le pipeline à chaque `git push`, et **lire** son journal, ses étapes et ses résultats de tests.
* **Constater** qu'un test cassé bloque la chaîne, puis la réparer.
* **Construire** l'image Docker de l'API et la **publier** dans le registre de l'usine, avec un tag unique.
* **Comparer** un pipeline Jenkins avec ses équivalents GitHub Actions et GitLab CI.

> Programme MG7080 : chapitre 5 « Intégration continue avec Jenkins et Pipeline as Code » · Objectif 4 · Durée indicative : **45 min**

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) : AWS CloudShell, puis `ssh bootstrap`. Vous modifiez le code dans le **Terminal `bootstrap`** et suivez le pipeline dans votre **navigateur**.
* **Fournis par le formateur :** l'URL du dépôt Padel365 sur le GitLab de l'usine, l'adresse de Jenkins et votre identifiant Jenkins, l'adresse du registre d'images.
* **Branche de départ :** `pratique-5.1-depart` (pas de `Jenkinsfile`).
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**.

</div>

---

## Contexte Métier

À l'Atelier 03, l'équipe a déployé Padel365 sur Kubernetes avec Helm. Mais les images déployées sont construites **à la main** sur un poste : la semaine dernière, une image a été poussée sans que les tests aient tourné, et une autre a écrasé le tag d'un collègue. Personne ne sait plus quelle image vient de quel commit.

L'équipe décide que **chaque `git push` déclenche un pipeline Jenkins** qui compile, teste, construit l'image et la publie dans le registre, avec un tag qui désigne le commit. Le pipeline est décrit dans un fichier `Jenkinsfile`, versionné avec le code : c'est le **Pipeline as Code**.

Votre mission : écrire ce pipeline sur votre branche, en partant d'un pipeline minimal, et l'enrichir jusqu'à publier l'image de l'API.

```text
git push ─► GitLab ─(webhook)─► Jenkins ─► Build ─► Tests ─► Image ─► Publier ─► registre de l'usine
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Remplacez partout `<prenom>` par votre prénom en minuscules, sans accent (exemple : `lea`).
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, puis `Ctrl+O` et `Entrée` pour enregistrer, `Ctrl+X` pour quitter. Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer votre branche

**AWS CloudShell**

```bash
ssh bootstrap
```

**Terminal `bootstrap`**

```bash
git clone https://gitlab.local/padel365/padel365.git ~/padel365-ci
cd ~/padel365-ci
git switch pratique-5.1-depart
git switch -c feature/ci-<prenom>
ls
```

Git demande votre identifiant GitLab, puis votre **jeton d'accès** comme mot de passe (voir l'[Atelier 01](../01-Git-Workflow-Collaboratif/README.md)). Le dépôt n'a pas de `Jenkinsfile` : c'est vous qui allez l'écrire.

---

## Exercice 1 : Un premier pipeline

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un pipeline déclaratif est un fichier texte, à la racine du dépôt, que Jenkins lit à chaque exécution.
* Un **push** sur votre branche suffit à déclencher le pipeline : le formateur a relié GitLab à Jenkins par un **webhook**.

</div>

### Étape 1 : Écrire le pipeline minimal

**Terminal `bootstrap`**

```bash
nano Jenkinsfile
```

```groovy
pipeline {
  agent { label 'docker' }

  stages {
    stage('Outils') {
      steps {
        echo "Pipeline de <prenom>, branche ${env.BRANCH_NAME}"
        sh 'java -version && mvn -v && docker --version'
      }
    }
  }
}
```

| Mot-clé | Rôle |
| :--- | :--- |
| `pipeline` | Bloc racine d'un pipeline **déclaratif** |
| `agent { label 'docker' }` | La machine qui exécute le pipeline : un **agent** Jenkins portant l'étiquette `docker` (Maven, Java 21 et Docker y sont installés) |
| `stages` / `stage('…')` | Les étapes du pipeline, exécutées **dans l'ordre**, chacune affichée séparément dans Jenkins |
| `steps` | Les commandes d'une étape : `echo` (message), `sh` (commande shell) |

### Étape 2 : Pousser et observer

**Terminal `bootstrap`**

```bash
git add Jenkinsfile
git commit -m "ci: pipeline minimal"
git push -u origin feature/ci-<prenom>
```

Ouvrez Jenkins dans votre navigateur, puis le job **`padel365`**. En quelques secondes, votre branche `feature/ci-<prenom>` y apparaît et un premier build démarre. Ouvrez ce build, puis son journal (**Console Output**).

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Vous n'avez cliqué sur aucun bouton de lancement. Qu'est-ce qui a déclenché le build ?
2. Quelle valeur a pris `${env.BRANCH_NAME}` dans le journal ? Qui l'a fournie ?
3. Où se trouve le `Jenkinsfile` que Jenkins exécute : sur Jenkins, ou dans votre dépôt ? Quel avantage ?

</div>

---

## Exercice 2 : Compiler et tester à chaque push

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Le pipeline rejoue **les mêmes commandes** que sur un poste, mais sur une machine propre et à chaque push : c'est l'**intégration continue**.
* Un test qui échoue **arrête** le pipeline : rien de cassé ne va plus loin.

</div>

### Étape 1 : Ajouter les étapes Build et Tests

Dans `Jenkinsfile`, **après** l'étape `Outils` (dans le bloc `stages`), ajoutez :

```groovy
    stage('Build') {
      steps {
        dir('api') { sh 'mvn -B -DskipTests package' }
      }
    }

    stage('Tests') {
      steps {
        dir('api') { sh 'mvn -B verify' }
      }
      post {
        always { junit 'api/target/surefire-reports/*.xml' }
      }
    }
```

`dir('api')` exécute les commandes dans le dossier de l'API. Le bloc `post { always { junit … } }` publie les résultats des tests dans Jenkins, **que les tests réussissent ou non**.

**Terminal `bootstrap`**

```bash
git commit -am "ci: build et tests"
git push
```

Dans Jenkins, suivez le nouveau build : les étapes `Outils`, `Build` et `Tests` s'enchaînent. À la fin, la page du build affiche un lien **Test Result** : ouvrez-le.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de tests ont été exécutés ? Dans quelles classes ?
2. Pourquoi `mvn package` est-il lancé avec `-DskipTests` dans l'étape `Build` ?

</div>

### Étape 2 : Casser un test, puis le réparer

Simulez une régression : le test `victoire_en_deux_sets` attend que l'équipe A gagne `6-4 6-3`. Faites-lui attendre l'équipe B :

**Terminal `bootstrap`**

```bash
sed -i '15s/Equipe.A/Equipe.B/' api/src/test/java/fr/padel365/match/ScoreTest.java
git diff
git commit -am "test: régression volontaire"
git push
```

Le build passe au **rouge** : l'étape `Tests` échoue et la suite du pipeline n'est pas exécutée. Lisez la cause dans **Test Result**, puis annulez ce commit et poussez :

**Terminal `bootstrap`**

```bash
git revert --no-edit HEAD
git push
```

Le build suivant repasse au vert.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Qui a prévenu l'équipe de la régression, et combien de temps après le push ?
2. Pourquoi `git revert` plutôt que `git reset` sur une branche déjà poussée ?

</div>

---

## Exercice 3 : Construire et publier l'image

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* L'image publiée est l'**artefact** du pipeline : elle porte un tag unique, qui relie l'image au commit.
* Les secrets (identifiants du registre) restent dans Jenkins : le `Jenkinsfile` ne contient que leur **identifiant**.

</div>

### Étape 1 : Nommer l'image

Ajoutez, juste **après** la ligne `agent { label 'docker' }`, un bloc `environment` :

```groovy
  environment {
    PRENOM        = '<prenom>'
    REGISTRY_HOST = "${env.PADEL365_REGISTRY_HOST ?: 'registry.local'}"
    TAG           = "ci-${PRENOM}-${env.GIT_COMMIT.take(8)}"
    IMAGE_API     = "${REGISTRY_HOST}/padel365/padel365/api:${TAG}"
  }
```

| Variable | Valeur |
| :--- | :--- |
| `REGISTRY_HOST` | L'adresse du registre de l'usine, réglée une fois pour toutes dans Jenkins par le formateur |
| `TAG` | `ci-`, votre prénom et les 8 premiers caractères du commit : deux stagiaires ne peuvent pas écraser l'image l'un de l'autre |
| `IMAGE_API` | Le nom complet de l'image : registre, projet GitLab `padel365/padel365`, image `api`, tag |

### Étape 2 : Construire l'image

Ajoutez une étape `Image` après `Tests`. Écrivez vous-même la commande : c'est celle de l'[Atelier 02](../02-Conteneurisation-Docker/README.md), avec le nom `$IMAGE_API` et le dossier `api/`.

```groovy
    stage('Image') {
      steps {
        sh '???'
      }
    }
```

<details class="tip" markdown>
<summary><strong>Indice : la commande de construction</strong></summary>

`docker build -t <nom de l'image> <dossier contenant le Dockerfile>`. Avec des guillemets simples, `$IMAGE_API` est remplacée par le shell de l'agent, pas par Jenkins.

</details>

### Étape 3 : Publier l'image

Ajoutez enfin l'étape `Publier`, après `Image` :

```groovy
    stage('Publier') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'registry',
            usernameVariable: 'U', passwordVariable: 'P')]) {
          sh 'echo $P | docker login $REGISTRY_HOST -u $U --password-stdin'
          sh 'docker push $IMAGE_API'
        }
      }
    }
```

Et, **après** la fermeture du bloc `stages`, juste avant la dernière accolade du fichier, ce bloc qui archive le jar et se déconnecte du registre :

```groovy
  post {
    success { archiveArtifacts artifacts: 'api/target/padel365-api.jar', fingerprint: true }
    always  { sh 'docker logout $REGISTRY_HOST || true' }
  }
```

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Les guillemets simples protègent le secret</strong></p>

Écrivez `sh 'echo $P | …'` avec des guillemets **simples** : c'est le shell qui lit `$P`, et Jenkins masque sa valeur dans le journal. Avec des guillemets doubles, Groovy insérerait le mot de passe en clair dans la commande, et Jenkins le signalerait comme une fuite possible.

</div>

**Terminal `bootstrap`**

```bash
git commit -am "ci: image et publication"
git push
```

### Étape 4 : Vérifier l'image publiée

Dans le journal du build, relevez la ligne `docker push` et le tag publié. Récupérez ensuite l'image depuis `bootstrap`, comme le fera Kubernetes :

**Terminal `bootstrap`**

```bash
docker login <adresse du registre>
docker pull <adresse du registre>/padel365/padel365/api:ci-<prenom>-<8 premiers caractères du commit>
git log -1 --format=%H
```

`docker login` demande votre identifiant GitLab et votre jeton (portée `read_registry` suffisante).

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Comment savez-vous, à partir du seul tag de l'image, de quel commit elle vient ?
2. Le `Jenkinsfile` contient-il le mot de passe du registre ? Où est-il stocké ?
3. Sur la page du build, quel autre artefact Jenkins a-t-il conservé ? À quoi sert-il ?

</div>

---

## Exercice 4 : Jenkins, GitHub Actions, GitLab CI

Le même pipeline, réduit à « compiler et tester à chaque push », s'écrit ainsi dans les trois outils :

**Jenkins (`Jenkinsfile`)**

```groovy
pipeline {
  agent { label 'docker' }
  stages {
    stage('Tests') {
      steps {
        dir('api') { sh 'mvn -B verify' }
      }
    }
  }
}
```

**GitHub Actions (`.github/workflows/ci.yml`)**

```yaml
on: push
jobs:
  tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { distribution: temurin, java-version: 21 }
      - run: mvn -B verify
        working-directory: api
```

**GitLab CI (`.gitlab-ci.yml`)**

```yaml
tests:
  stage: test
  image: maven:3.9-eclipse-temurin-21
  script:
    - cd api && mvn -B verify
```

| Notion | Jenkins | GitHub Actions | GitLab CI |
| :--- | :--- | :--- | :--- |
| Fichier du pipeline | `Jenkinsfile` (racine) | `.github/workflows/*.yml` | `.gitlab-ci.yml` (racine) |
| Déclencheur | webhook du dépôt, scan de branches | `on: push`, `on: pull_request`… | push, Merge Request, planification |
| Machine d'exécution | **agent** (`agent { label … }`) | **runner** (`runs-on`) | **runner** (`image:` Docker) |
| Unité de travail | `stage`, exécutées dans l'ordre | `job`, **en parallèle** sauf `needs:` | `job` regroupés par `stage` |
| Condition | `when { branch 'main' }` | `if:` / filtres `branches:` | `rules:` |
| Secrets | Credentials Jenkins (`withCredentials`) | `secrets.NOM` | variables CI/CD masquées |
| Artefact | `archiveArtifacts`, `junit` | `actions/upload-artifact` | `artifacts:` |

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Le `Jenkinsfile` complet de Padel365 (branche `main`) contient `when { branch 'main' }` sur l'étape `Publier`. Sur votre branche `feature/ci-<prenom>`, cette étape s'exécuterait-elle ? Quel est l'équivalent dans GitHub Actions ?
2. Votre équipe héberge déjà son code sur GitLab. Quel argument pour GitLab CI ? Et pour garder Jenkins ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : l'image du frontend et les étapes en parallèle</strong></summary>

Ajoutez une variable `IMAGE_WEB` et construisez aussi l'image `web/`. Les deux constructions sont indépendantes : placez-les dans un bloc `parallel` à l'intérieur de l'étape `Image`, comme deux jobs GitHub Actions sans `needs:`.

```groovy
    stage('Image') {
      parallel {
        stage('API') { steps { sh 'docker build -t $IMAGE_API api/' } }
        stage('Web') { steps { sh 'docker build -t $IMAGE_WEB web/' } }
      }
    }
```

</details>

---

## À retenir

* Le pipeline est du **code** : le `Jenkinsfile` vit dans le dépôt, évolue sur une branche et se relit en Merge Request comme le reste.
* Un **webhook** GitLab déclenche le pipeline à chaque push : compiler et tester ne dépend plus de la mémoire de chacun.
* Les étapes (`stage`) s'enchaînent dans l'ordre ; une étape qui échoue **arrête** la chaîne : un test cassé ne produit pas d'image.
* L'**artefact** publié (image, jar) porte un tag unique qui le relie à son commit.
* Les secrets restent dans Jenkins (`withCredentials`), jamais dans le `Jenkinsfile`, et passent au shell entre guillemets simples.

Chaque push produit désormais une image testée et tracée. Reste un geste manuel en amont : les environnements de recette qui accueillent ces images sont encore montés à la main dans la console AWS, et divergent d'une fois sur l'autre. L'Atelier 05 les décrit en **code** avec OpenTofu et Ansible.

---

## Critères de Validation (Checklist)

- [ ] `Jenkinsfile` est à la racine de votre branche `feature/ci-<prenom>`, avec les étapes `Outils`, `Build`, `Tests`, `Image` et `Publier`.
- [ ] Un `git push` déclenche un build de `feature/ci-<prenom>` dans le job `padel365`, sans clic.
- [ ] Le build avec un test cassé est rouge et s'arrête à l'étape `Tests` ; le build suivant (`git revert`) est vert.
- [ ] La page du dernier build affiche les résultats de tests et le jar archivé.
- [ ] `docker pull <registre>/padel365/padel365/api:ci-<prenom>-<commit>` récupère votre image depuis `bootstrap`.
- [ ] Vous savez situer `agent`, `stage`, `when` et `withCredentials` par rapport à leurs équivalents GitHub Actions et GitLab CI.
