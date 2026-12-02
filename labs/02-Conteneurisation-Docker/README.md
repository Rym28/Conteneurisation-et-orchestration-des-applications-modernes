# Atelier 02 : Conteneuriser Padel365 avec Docker

### Objectifs Pédagogiques :
* **Comparer** une image construite en une étape et une image **multi-stage**, en taille, en contenu et en utilisateur d'exécution.
* **Écrire** le Dockerfile multi-stage de l'API à partir d'une liste de spécifications, et **exploiter le cache** de construction.
* **Décrire** l'application complète (base, API, frontend) dans un fichier `compose.yaml` et la **lancer** en une commande.
* **Distinguer** la couche d'écriture d'un conteneur, perdue à sa suppression, d'un **volume**, qui conserve les données.

> Programme MG7080 : chapitre 3 « Conteneurisation d'une application avec Docker » · Objectif 3 · Durée indicative : **45 min**

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). AWS CloudShell est ouvert en région `us-east-1` et `ssh bootstrap` fonctionne. Docker est déjà installé sur `bootstrap`.
* **Fournis par le formateur :** l'URL du dépôt Padel365 sur GitLab, votre identifiant et votre jeton d'accès GitLab (voir l'[Atelier 01](../01-Git-Workflow-Collaboratif/README.md)).
* **Branche de départ :** `pratique-3.1-depart`.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**.

</div>

---

## Contexte Métier

À l'Atelier 01, l'équipe Padel365 a adopté les branches, les Merge Requests et la revue, et l'API dit enfin quelle version elle exécute (`GET /api/version`). Mais chaque nouveau développeur perd une demi-journée à installer Java 21, Maven, Node 22 et PostgreSQL 17 dans les bonnes versions, et la recette tourne avec un JDK différent de la production. Phrase la plus entendue : « ça marche sur mon poste ».

L'équipe décide d'**emballer** chaque composant dans une image Docker, construite toujours de la même façon, et de décrire l'application complète dans un fichier `compose.yaml`.

```text
compose.yaml ── web  (React + Nginx, port 8080) ──/api──> api (Spring Boot, Java 21) ──> db (PostgreSQL 17)
                                                                                         └─ volume pgdata
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Les encadrés **« Résultat attendu »** montrent ce que votre terminal doit afficher : ouvrez-les **après** avoir lancé les commandes.
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, puis `Ctrl+O` et `Entrée` pour enregistrer, `Ctrl+X` pour quitter. Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

### 0.1 Ouvrir le terminal

**AWS CloudShell**

```bash
ssh bootstrap
```

### 0.2 Récupérer Padel365

**Terminal `bootstrap`**

```bash
git clone https://gitlab.local/padel365/padel365.git ~/padel365
cd ~/padel365
git switch pratique-3.1-depart
ls api
```

Git demande votre identifiant GitLab, puis votre **jeton d'accès** comme mot de passe. Le dossier `api` ne contient que `Dockerfile.simple`, `pom.xml` et `src` : le vrai Dockerfile reste à écrire.

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`**

```bash
cd ~/padel365 && docker compose down -v
cd ~ && rm -rf ~/padel365
```

Puis reprenez l'étape 0.2.

</details>

---

## Exercice 1 : Du Dockerfile naïf au Dockerfile multi-stage

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Une image construite en **une seule étape** embarque tout ce qui a servi à la construire : compilateur, sources, cache Maven.
* Le **multi-stage** sépare la construction de l'exécution : seule l'application part en production, dans une image plus petite, moins exposée, et lancée sans les droits root.

</div>

### Étape 1 : Construire le contre-exemple

`api/Dockerfile.simple` construit l'API en une seule étape. Lisez-le, puis lancez sa construction (2 à 3 minutes : Maven télécharge ses dépendances) :

**Terminal `bootstrap`**

```bash
cat api/Dockerfile.simple
docker build -f api/Dockerfile.simple -t padel365/api:simple api
```

Pendant la construction, lisez la suite.

### Étape 2 : Écrire le Dockerfile multi-stage

Créez d'abord `api/.dockerignore`, qui exclut du **contexte de construction** ce que Docker n'a pas à recevoir :

**Terminal `bootstrap`**

```bash
cat > api/.dockerignore <<'EOF'
target/
.git
.idea
*.iml
.vscode
.env
Dockerfile*
EOF
```

Puis créez `api/Dockerfile` (`nano api/Dockerfile`) en respectant les spécifications suivantes :

**Étape `build` (construction)**

1. Image de base : `maven:3.9-eclipse-temurin-21`, étape nommée `build`.
2. Répertoire de travail : `/src`.
3. Copier **d'abord** le seul `pom.xml`, puis télécharger les dépendances : `mvn -B -q dependency:go-offline`.
4. Copier ensuite le dossier `src`, puis construire sans lancer les tests : `mvn -B -q package -DskipTests`. Le JAR produit est `/src/target/padel365-api.jar`.

**Étape finale (exécution)**

5. Image de base : `eclipse-temurin:21-jre-alpine` (un JRE seul, pas de JDK ni de Maven).
6. Répertoire de travail : `/app`.
7. Créer un utilisateur non root d'UID **10001** : `RUN addgroup -S -g 10001 app && adduser -S -u 10001 -G app app`.
8. Copier le JAR depuis l'étape `build` sous le nom `app.jar`.
9. Passer sur l'utilisateur `10001`, exposer le port `8080`.
10. Démarrer l'application, au **format exec** (tableau JSON) : `java -XX:MaxRAMPercentage=75 -jar app.jar`.

<details class="tip" markdown>
<summary><strong>Indice : les instructions utiles</strong></summary>

`FROM … AS build`, `WORKDIR`, `COPY`, `RUN`, `COPY --from=build …`, `USER`, `EXPOSE`, `ENTRYPOINT ["…", "…"]`.

</details>

<details class="tip" markdown>
<summary><strong>Indice : le Dockerfile complet</strong></summary>

```dockerfile
# --- Étape 1 : construction (JDK + Maven) ---
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src
# pom.xml d'abord : les dépendances ne sont retéléchargées que si le pom change
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q package -DskipTests

# --- Étape 2 : exécution (JRE seul, utilisateur non root) ---
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
# UID numérique : Kubernetes peut ainsi vérifier runAsNonRoot
RUN addgroup -S -g 10001 app && adduser -S -u 10001 -G app app
COPY --from=build /src/target/padel365-api.jar app.jar
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s \
  CMD wget -qO- localhost:8080/actuator/health || exit 1
# la JVM respecte la mémoire allouée au conteneur
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]
```

Le `HEALTHCHECK` (bonus) permet à Docker, puis à Compose, de savoir si l'API répond.

</details>

### Étape 3 : Construire et comparer

**Terminal `bootstrap`**

```bash
docker build -t padel365/api:dev api
docker images padel365/api
docker run --rm --entrypoint id padel365/api:simple
docker run --rm --entrypoint id padel365/api:dev
docker history padel365/api:dev
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

```text
REPOSITORY     TAG      SIZE
padel365/api   dev      415MB
padel365/api   simple   1.13GB

uid=0(root) gid=0(root) groups=0(root)
uid=10001(app) gid=10001(app) groups=10001(app)
```

`docker history` liste les couches de l'image finale : on n'y trouve ni Maven ni les sources, seulement le JRE, l'utilisateur `app` et `app.jar`.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel rapport de taille entre les deux images ? Qu'est-ce qui, dans l'image `simple`, ne sert à rien à l'exécution ?
2. Sous quel utilisateur tourne chaque image ? Pourquoi est-ce important si l'application est compromise ?
3. Une image plus petite, qu'est-ce que cela change pour le registre, pour le temps de déploiement sur dix serveurs, et pour la facture ?
4. Pourquoi `.dockerignore` exclut-il `target/` et `.env` ?

</div>

---

## Exercice 2 : Construire et tester l'image

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Docker réutilise une couche (`CACHED`) tant que ce qui la précède n'a pas changé : l'**ordre** des instructions du Dockerfile décide de la vitesse des constructions suivantes.
* Une image se teste en la lançant ; une API seule ne suffit pas, elle a besoin de sa base.

</div>

### Étape 1 : Observer le cache

Modifiez une ligne de code, sans toucher au `pom.xml`, puis reconstruisez :

**Terminal `bootstrap`**

```bash
sed -i 's|quelle version tourne|quelle version de Padel365 tourne|' api/src/main/java/fr/padel365/version/VersionController.java
docker build --progress=plain -t padel365/api:dev api 2>&1 | grep -E "CACHED|DONE [0-9.]+s$" | tail -12
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelles étapes sont `CACHED` ? Laquelle est rejouée, et pourquoi ?
2. Avec `Dockerfile.simple` (`COPY . .` avant `mvn package`), que se passerait-il au moindre changement de code ?
3. Qu'est-ce qui forcerait Docker à retélécharger toutes les dépendances Maven ?

</div>

### Étape 2 : Lancer l'API seule

**Terminal `bootstrap`**

```bash
docker run --rm --name api-seule padel365/api:dev 2>&1 | grep -E "Connection refused|Application run failed"
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

```text
… ERROR … o.s.boot.SpringApplication : Application run failed
Caused by: java.net.ConnectException: Connection refused (connect failed)
```

</details>

L'API démarre, cherche sa base PostgreSQL, ne la trouve pas et s'arrête. Il faudrait lancer la base, créer un réseau commun, passer l'adresse et le mot de passe à l'API, puis lancer le frontend… Docker Compose décrit tout cela dans un fichier.

---

## Exercice 3 : Lancer l'application avec Docker Compose

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `compose.yaml` décrit les services, leurs images, leurs dépendances et leurs volumes : `docker compose up` crée le réseau commun, où chaque service est joignable **par son nom**.
* Ce qu'un conteneur écrit dans sa propre couche disparaît avec lui ; ce qu'il écrit dans un **volume** survit.

</div>

### Étape 1 : Compléter `compose.yaml`

**Terminal `bootstrap`**

```bash
cat compose.yaml
cat .env.example
cp .env.example .env
```

`compose.yaml` ne décrit que la base `db`. Ajoutez (`nano compose.yaml`), **entre** le service `db` et la clé `volumes:`, les deux services suivants :

* **`api`**
    * se construit depuis le dossier `./api` et produit l'image `padel365/api:dev` ;
    * démarre seulement quand `db` est **en bonne santé** (`condition: service_healthy`) ;
    * reçoit les variables `SPRING_DATASOURCE_URL` = `jdbc:postgresql://db:5432/padel365`, `SPRING_DATASOURCE_USERNAME` = `postgres`, `SPRING_DATASOURCE_PASSWORD` = `${DB_PASSWORD}` et `GIT_COMMIT` = `${GIT_COMMIT:-local}` ;
    * publie son port 8080 sur le port **8081** de `bootstrap`.
* **`web`**
    * se construit depuis le dossier `./web` et produit l'image `padel365/web:dev` ;
    * dépend de `api` ;
    * reçoit la variable `API_URL` = `http://api:8080` ;
    * publie son port 8080 sur le port **8080** de `bootstrap`.

<details class="tip" markdown>
<summary><strong>Indice : la syntaxe d'un service</strong></summary>

```yaml
  nom:
    build: ./dossier
    image: depot/nom:tag
    depends_on:
      autre: { condition: service_healthy }
    environment:
      VARIABLE: valeur
    ports:
      - "port_bootstrap:port_conteneur"
```

</details>

<details class="tip" markdown>
<summary><strong>Indice : les deux services complets</strong></summary>

```yaml
  api:
    build: ./api
    image: padel365/api:dev
    depends_on:
      db: { condition: service_healthy }
    environment:
      SPRING_DATASOURCE_URL: jdbc:postgresql://db:5432/padel365
      SPRING_DATASOURCE_USERNAME: postgres
      SPRING_DATASOURCE_PASSWORD: ${DB_PASSWORD}
      GIT_COMMIT: ${GIT_COMMIT:-local}
    ports:
      - "8081:8080"

  web:
    build: ./web
    image: padel365/web:dev
    depends_on: [api]
    environment:
      API_URL: http://api:8080
    ports:
      - "8080:8080"
```

</details>

### Étape 2 : Lancer l'application

Le témoin de version de l'Atelier 01 va servir : passez à l'API le commit Git en cours.

**Terminal `bootstrap`**

```bash
GIT_COMMIT=$(git rev-parse --short HEAD) docker compose up -d --build
docker compose ps
curl -s localhost:8080/api/version; echo
curl -s localhost:8080/api/classement | head -c 200; echo
```

La première construction du frontend prend une à deux minutes. Si `docker compose ps` montre l'API `health: starting`, attendez quelques secondes et relancez-le.

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

```text
NAME             IMAGE                SERVICE   STATUS
padel365-api-1   padel365/api:dev     api       Up (healthy)
padel365-db-1    postgres:17-alpine   db        Up (healthy)
padel365-web-1   padel365/web:dev     web       Up (healthy)

{"application":"padel365-api","version":"1.4.0","commit":"<votre commit>"}
[{"rang":1,"joueurId":4,"joueur":"Inès Dubois","club":"Smash Arena","matchs":6,…
```

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans `compose.yaml`, l'API se connecte à `db:5432`. Comment le nom `db` est-il résolu ?
2. Le navigateur appelle `/api/version` sur le port 8080, celui du **frontend**. Qui relaie la requête jusqu'à l'API ?
3. La valeur `commit` affichée correspond-elle à `git log --oneline -1` ? À quoi cela servira-t-il quand l'application tournera sur un cluster ?

</div>

### Étape 3 : Vérifier la persistance des données

Enregistrez un match, puis supprimez et recréez les conteneurs :

**Terminal `bootstrap`**

```bash
curl -s -X POST localhost:8080/api/matchs -H 'Content-Type: application/json' \
  -d '{"joueLe":"2026-12-02","lieu":"Atelier 02","joueurA1":1,"joueurA2":2,"joueurB1":3,"joueurB2":4,"score":"6-4 6-3"}'; echo
curl -s localhost:8080/api/matchs | jq length
docker compose down
docker compose up -d
sleep 20; curl -s localhost:8080/api/matchs | jq length
```

Puis recommencez avec l'option `-v` :

**Terminal `bootstrap`**

```bash
docker compose down -v
docker compose up -d
sleep 20; curl -s localhost:8080/api/matchs | jq length
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

`13` matchs après l'enregistrement, toujours `13` après `down` puis `up`, et de nouveau `12` (les données de démonstration) après `down -v` puis `up`.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi le match enregistré survit-il à `docker compose down` ? Où PostgreSQL l'a-t-il écrit ?
2. Que supprime l'option `-v` ? Dans quel cas l'utiliser, et dans quel cas surtout pas ?
3. Si la base écrivait ses fichiers dans la couche d'écriture du conteneur, sans volume, que deviendraient les données à chaque mise à jour de l'image PostgreSQL ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : publier l'image dans le registre de l'usine</strong></summary>

Une image ne sert à d'autres machines que si elle est publiée dans un **registre**. Avec l'adresse du registre GitLab donnée par le formateur, connectez-vous avec votre identifiant GitLab et un jeton d'accès portant les portées `read_registry` et `write_registry` (l'image `web` se publie de la même façon, sous `…/padel365/padel365/web`) :

**Terminal `bootstrap`**

```bash
docker login <registre>
docker tag padel365/api:dev <registre>/padel365/padel365/api:<prenom>
docker push <registre>/padel365/padel365/api:<prenom>
```

Le nom de l'image indique où la pousser : `<registre>/<groupe>/<projet>/<image>:<tag>`. À l'Atelier 04, c'est Jenkins qui construira et poussera les images à chaque commit.

</details>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : factoriser avec une ancre YAML</strong></summary>

Quand plusieurs services partagent les mêmes réglages (redémarrage automatique, rotation des journaux), une extension `x-…` et une ancre évitent de les répéter :

```yaml
x-commun: &commun
  restart: unless-stopped
  logging:
    options: { max-size: "10m", max-file: "3" }

services:
  api:
    <<: *commun
    build: ./api
    # …
```

`docker compose config` affiche le fichier tel que Compose le comprend, ancres développées.

</details>

### Étape 4 : Nettoyer

**Terminal `bootstrap`**

```bash
docker compose down -v
```

---

## À retenir

* Une image **multi-stage** n'embarque que ce qui sert à l'exécution : ici 415 Mo au lieu de 1,13 Go, sans Maven ni sources, et un utilisateur non root.
* L'**ordre** du Dockerfile fait le cache : ce qui change rarement (`pom.xml`, dépendances) d'abord, le code ensuite.
* `.dockerignore` limite le contexte de construction et évite d'envoyer `target/` ou des secrets (`.env`).
* `compose.yaml` décrit toute l'application ; les services se joignent par leur **nom** sur le réseau que Compose crée.
* La couche d'écriture d'un conteneur disparaît avec lui ; les données durables vont dans un **volume**.

Padel365 s'installe maintenant partout de la même façon, en une commande. Mais tout tourne sur **un seul hôte** : si `bootstrap` tombe, l'application tombe, et rien ne redémarre ni ne monte en charge tout seul. L'Atelier 03 la déploie sur le **cluster Kubernetes**.

---

## Critères de Validation (Checklist)

- [ ] `docker images padel365/api` montre l'image `dev` nettement plus petite que l'image `simple`.
- [ ] `docker run --rm --entrypoint id padel365/api:dev` affiche `uid=10001(app)`.
- [ ] Une reconstruction après modification du seul code Java montre l'étape `dependency:go-offline` en `CACHED`.
- [ ] `docker compose ps` montre `db`, `api` et `web` à l'état `healthy`.
- [ ] `curl -s localhost:8080/api/version` affiche votre commit Git (`git rev-parse --short HEAD`).
- [ ] Un match enregistré survit à `docker compose down` puis `up`, et disparaît après `down -v`.
