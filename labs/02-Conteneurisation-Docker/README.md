# Atelier 02 : Conteneuriser Padel365 avec Docker

### Objectifs Pédagogiques :
* **Comparer** une image construite en une étape et une image **multi-stage**, en taille, en contenu et en utilisateur d'exécution.
* **Écrire** le Dockerfile multi-stage de l'API à partir d'une liste de spécifications, et **exploiter le cache** de construction.
* **Décrire** l'application complète (base, API, frontend) dans un fichier `compose.yaml` et la **lancer** en une commande.
* **Distinguer** la couche d'écriture d'un conteneur, perdue à sa suppression, d'un **volume**, qui conserve les données.

> Programme MG7080 : chapitre 3 « Conteneurisation d'une application avec Docker » · Objectif 3

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). AWS CloudShell est ouvert en région `us-east-1` et `ssh bootstrap` fonctionne. Docker et `jq` sont déjà installés sur `bootstrap`.
* **Fournis par le formateur :** votre identifiant GitLab.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab (exercice 1, étape 4).
* Les adresses de l'usine (`$GITLAB_URL`, `$REGISTRE`) ont été enregistrées à l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) ; si `echo $GITLAB_URL` n'affiche rien, fermez puis rouvrez le terminal `bootstrap`.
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
* **C'est vous qui écrivez.** Un tableau vous dit ce qu'il faut obtenir ; les encadrés **« Indice »** vous aident par paliers. Cherchez d'abord. Une commande déjà vue n'est plus donnée : retrouvez-la dans le cours ou avec `--help`.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Les encadrés **« Résultat attendu »** montrent ce que votre terminal doit afficher : ouvrez-les **après** avoir lancé les commandes.
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, puis `Ctrl+O` et `Entrée` pour enregistrer, `Ctrl+X` pour quitter. Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

### 0.1 Ouvrir le terminal

**À faire :** connectez-vous à `bootstrap` ; le prompt devient `ubuntu@bootstrap`.

**AWS CloudShell**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

### 0.2 Récupérer Padel365

**À faire :** clonez Padel365, placez-vous sur la branche de départ et constatez que l'API n'a pas encore de Dockerfile.

**Terminal `bootstrap`**

```bash
# Clone Padel365, sauf si vous l'avez déjà fait dans un atelier précédent
[ -d ~/padel365 ] || git clone "$GITLAB_URL/padel365/padel365.git" ~/padel365
# Se place dans le dépôt
cd ~/padel365
# Met de côté d'éventuels restes d'un atelier précédent
git stash -u
# Récupère les branches à jour
git fetch origin
# Bascule sur la branche de départ de l'atelier
git switch pratique-3.1-depart
# Liste le dossier de l'API (fichiers cachés compris)
ls -a api
```

Git demande votre identifiant GitLab, puis votre **jeton d'accès** comme mot de passe. Le dossier `api` ne contient que `Dockerfile.simple`, `pom.xml` et `src` : le vrai Dockerfile reste à écrire.

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**À faire :** supprimez les conteneurs, le volume et la copie du dépôt, puis reprenez l'étape 0.2.

**Terminal `bootstrap`**

```bash
# Arrête l'application et supprime ses conteneurs et son volume
cd ~/padel365 && docker compose down -v
# Supprime la copie du dépôt
cd ~ && rm -rf ~/padel365
```

</details>

---

## Exercice 1 : Du Dockerfile naïf au Dockerfile multi-stage

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Une image construite en **une seule étape** embarque tout ce qui a servi à la construire : compilateur, sources, cache Maven.
* Le **multi-stage** sépare la construction de l'exécution : seule l'application part en production, dans une image plus petite, moins exposée, et lancée sans les droits root.

</div>

### Étape 1 : Construire le contre-exemple, en arrière-plan

`api/Dockerfile.simple` construit l'API en une seule étape. Sa construction prend plusieurs minutes (Maven télécharge ses dépendances) : lancez-la en arrière-plan et passez à l'étape 2 pendant ce temps.

**À faire :** lisez le contre-exemple, puis lancez sa construction en arrière-plan.

**Terminal `bootstrap`**

```bash
# Affiche le Dockerfile en une seule étape
cat api/Dockerfile.simple
# Construit l'image padel365/api:simple en arrière-plan ; le journal va dans /tmp/simple.log
docker build -f api/Dockerfile.simple -t padel365/api:simple api > /tmp/simple.log 2>&1 &
```

### Étape 2 : Écrire le Dockerfile multi-stage

**À faire :** créez `api/.dockerignore`, qui exclut du **contexte de construction** ce que Docker n'a pas à recevoir.

**Terminal `bootstrap`**

```bash
# Crée le fichier api/.dockerignore (une exclusion par ligne)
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

**À faire :** créez `api/Dockerfile` en respectant les spécifications ci-dessous.

**Terminal `bootstrap`**

```bash
# Ouvre un fichier vide api/Dockerfile dans l'éditeur
nano api/Dockerfile
```

**Étape `build` (construction)**

1. Image de base : `maven:3.9-eclipse-temurin-21`, étape nommée `build`.
2. Répertoire de travail : `/src`.
3. Copier **d'abord** le seul `pom.xml`, puis télécharger les dépendances : `mvn -B -q dependency:go-offline`.
4. Copier ensuite le dossier `src`, puis construire sans lancer les tests : `mvn -B -q package -DskipTests`. Le JAR produit est `/src/target/padel365-api.jar`.

**Étape finale (exécution)**

5. Image de base : `eclipse-temurin:21-jre-alpine` (un JRE seul, ni JDK ni Maven).
6. Répertoire de travail : `/app`.
7. Créer un utilisateur non root d'UID **10001** : `RUN addgroup -S -g 10001 app && adduser -S -u 10001 -G app app`.
8. Copier le JAR depuis l'étape `build` sous le nom `app.jar`.
9. Passer sur l'utilisateur `10001`, exposer le port `8080`.
10. Déclarer un **contrôle de santé** : toutes les 30 s, avec un délai de 3 s, `wget -qO- http://127.0.0.1:8080/actuator/health`, et l'état `1` (malade) si la commande échoue.
11. Démarrer l'application au **format exec** (tableau JSON) : `java -XX:MaxRAMPercentage=75 -jar app.jar`.

<details class="tip" markdown>
<summary><strong>Indice : les instructions utiles</strong></summary>

`FROM … AS build`, `WORKDIR`, `COPY`, `RUN`, `COPY --from=build …`, `USER`, `EXPOSE`, `HEALTHCHECK --interval=… --timeout=… CMD …`, `ENTRYPOINT ["…", "…"]`.

</details>

<details class="tip" markdown>
<summary><strong>Indice : le squelette</strong></summary>

```dockerfile
FROM ??? AS ???
WORKDIR ???
COPY ??? .
RUN ???            # dépendances
COPY ??? ???
RUN ???            # construction

FROM ???
WORKDIR ???
RUN addgroup -S -g 10001 app && adduser -S -u 10001 -G app app
COPY --from=??? ??? app.jar
USER ???
EXPOSE ???
HEALTHCHECK --interval=??? --timeout=???   CMD ??? || exit 1
ENTRYPOINT ["???", "???", "-jar", "???"]
```

Le `HEALTHCHECK` permet à Docker, puis à Compose, de savoir si l'API répond : sans lui, `docker compose ps` affiche `Up` au lieu de `Up (healthy)`. Écrivez `127.0.0.1` et non `localhost` : dans une image Alpine, `localhost` peut désigner l'adresse IPv6 `::1`, sur laquelle le serveur n'écoute pas forcément.

</details>

### Étape 3 : Construire et comparer

**À faire :** construisez l'image multi-stage, attendez la fin du contre-exemple, puis comparez les deux images.

**Terminal `bootstrap`**

```bash
# Construit l'image multi-stage padel365/api:dev (plusieurs minutes la première fois)
docker build -t padel365/api:dev api
# Attend la fin de la construction lancée en arrière-plan à l'étape 1
wait; tail -n 2 /tmp/simple.log
# Compare la taille des deux images
docker images padel365/api
# Affiche l'utilisateur sous lequel tourne chaque image
docker run --rm --entrypoint id padel365/api:simple
# Affiche l'utilisateur qui exécute le conteneur
docker run --rm --entrypoint id padel365/api:dev
# Liste les couches de l'image multi-stage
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

`docker history` liste les couches de l'image finale : on n'y trouve ni Maven ni les sources, seulement le JRE, l'utilisateur `app` et `app.jar` (environ 63 Mo).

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

**À faire :** modifiez une ligne de code Java, sans toucher au `pom.xml`, puis reconstruisez et repérez les étapes reprises du cache.

**Terminal `bootstrap`**

```bash
# Modifie un commentaire du code Java (le pom.xml ne change pas)
sed -i 's|quelle version tourne|quelle version de Padel365 tourne|' api/src/main/java/fr/padel365/version/VersionController.java
# Reconstruit en mode détaillé et n'affiche que chaque étape suivie de son état
docker build --progress=plain -t padel365/api:dev api 2>&1 | grep -E -A1 "^#[0-9]+ \[(build|stage-1) [0-9]/[0-9]\]" | grep -E "\[|CACHED"
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

Les étapes `WORKDIR /src`, `COPY pom.xml .` et `RUN mvn -B -q dependency:go-offline` sont suivies de `CACHED` ; `COPY src ./src` et `RUN mvn -B -q package -DskipTests` sont rejouées.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelles étapes sont `CACHED` ? Pourquoi `COPY src ./src` est-elle rejouée ?
2. Avec `Dockerfile.simple` (`COPY . .` avant `mvn package`), que se passerait-il au moindre changement de code ?
3. Qu'est-ce qui forcerait Docker à retélécharger toutes les dépendances Maven ?

</div>

### Étape 2 : Lancer l'API seule

**À faire :** lancez l'image de l'API seule et constatez qu'elle s'arrête faute de base de données.

**Terminal `bootstrap`**

```bash
# Lance l'API sans base et ne garde que les lignes d'erreur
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

**À faire :** lisez le `compose.yaml` de départ et créez le fichier `.env` qui porte le mot de passe de la base.

**Terminal `bootstrap`**

```bash
# Affiche le compose.yaml de départ : seul le service db est décrit
cat compose.yaml
# Affiche le modèle de fichier d'environnement
cat .env.example
# Crée le fichier .env (jamais versionné) à partir du modèle
cp .env.example .env
```

**À faire :** ajoutez dans `compose.yaml` (`nano compose.yaml`), **entre** le service `db` et la clé `volumes:`, les deux services suivants.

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
<summary><strong>Indice : le squelette</strong></summary>

```yaml
  api:
    build: ???
    image: ???
    depends_on:
      ???: { condition: ??? }
    environment:
      SPRING_DATASOURCE_URL: ???
      ???: ???
    ports:
      - "???:???"

  web:
    build: ???
    image: ???
    depends_on: [???]
    environment:
      ???: ???
    ports:
      - "???:???"
```

</details>

### Étape 2 : Lancer l'application

Le témoin de version de l'Atelier 01 va servir : l'API recevra le commit Git en cours.

**À faire :** lancez l'application complète, vérifiez que les trois services sont en bonne santé, puis interrogez l'API à travers le frontend.

**Terminal `bootstrap`**

```bash
# Construit les images manquantes et lance db, api et web, en passant le commit Git à l'API
GIT_COMMIT=$(git rev-parse --short HEAD) docker compose up -d --build
# Affiche l'état des services (relancez-la tant que l'API est en « health: starting »)
docker compose ps
# Interroge l'API à travers le frontend (port 8080) : version et commit
curl -s localhost:8080/api/version; echo
# Affiche le début du classement
curl -s localhost:8080/api/classement | head -c 200; echo
```

La première construction du frontend prend une à deux minutes.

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

(colonnes abrégées)

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans `compose.yaml`, l'API se connecte à `db:5432`. Comment le nom `db` est-il résolu ?
2. La requête `/api/version` arrive sur le port 8080, celui du **frontend**. Qui la relaie jusqu'à l'API ?
3. La valeur `commit` affichée correspond-elle à `git log --oneline -1` ? À quoi cela servira-t-il quand l'application tournera sur un cluster ?

</div>

### Étape 3 : Vérifier la persistance des données

**À faire :** enregistrez un match, supprimez puis recréez les conteneurs, et vérifiez que le match est toujours là.

**Terminal `bootstrap`**

```bash
# Enregistre un match
curl -s -X POST localhost:8080/api/matchs -H 'Content-Type: application/json' \
  -d '{"joueLe":"2026-12-02","lieu":"Atelier 02","joueurA1":1,"joueurA2":2,"joueurB1":3,"joueurB2":4,"score":"6-4 6-3"}'; echo
# Compte les matchs enregistrés
curl -s localhost:8080/api/matchs | jq length
# Supprime les conteneurs (le volume est conservé)
docker compose down
# Recrée les conteneurs
docker compose up -d
# Laisse l'API redémarrer, puis recompte les matchs
sleep 20; curl -s localhost:8080/api/matchs | jq length
```

**À faire :** recommencez avec l'option `-v`, qui supprime aussi le volume, et comparez.

**Terminal `bootstrap`**

```bash
# Supprime les conteneurs ET le volume de la base
docker compose down -v
# Recrée les conteneurs : la base repart de zéro
docker compose up -d
# Laisse l'API redémarrer, puis recompte les matchs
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

Une image ne sert à d'autres machines que si elle est publiée dans un **registre**. Il vous faut l'adresse du registre GitLab, donnée par le formateur, et un jeton d'accès GitLab portant les portées `read_registry` et `write_registry`.

**À faire :** connectez-vous au registre, nommez l'image selon son chemin dans le registre, puis publiez-la.

**Terminal `bootstrap`**

```bash
# Se connecte au registre (identifiant GitLab, puis le jeton comme mot de passe)
docker login $REGISTRE
# Donne à l'image son nom dans le registre : <registre>/<groupe>/<projet>/<image>:<tag>
docker tag padel365/api:dev $REGISTRE/padel365/padel365/api:<prenom>
# Envoie l'image dans le registre
docker push $REGISTRE/padel365/padel365/api:<prenom>
```

L'image `web` se publie de la même façon, sous `$REGISTRE/padel365/padel365/web`. À l'Atelier 04, c'est Jenkins qui construira et publiera les images à chaque commit.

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

**À faire :** affichez le fichier tel que Compose le comprend, ancres développées.

**Terminal `bootstrap`**

```bash
# Affiche la configuration complète, ancres et variables résolues
docker compose config
```

</details>

### Étape 4 : Nettoyer

**À faire :** arrêtez l'application et supprimez son volume.

**Terminal `bootstrap`**

```bash
# Supprime les conteneurs, le réseau et le volume de l'application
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
- [ ] Une reconstruction après modification du seul code Java montre `dependency:go-offline` en `CACHED`.
- [ ] `docker compose ps` montre `db`, `api` et `web` à l'état `healthy`.
- [ ] `curl -s localhost:8080/api/version` affiche votre commit Git (`git rev-parse --short HEAD`).
- [ ] Un match enregistré survit à `docker compose down` puis `up`, et disparaît après `down -v`.
