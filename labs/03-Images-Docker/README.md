# Atelier 03 : Construire les images de Padel365

### Objectifs Pédagogiques :
* **Décrire** la chaîne d'exécution de Docker (client, démon `dockerd`, `containerd`, `runc`) en l'observant sur une machine réelle.
* **Écrire** le Dockerfile **multi-stage** de l'API à partir d'un squelette, et **comparer** deux images en taille, en contenu et en utilisateur d'exécution.
* **Exploiter** le cache de construction en ordonnant les instructions.
* **Nommer** une image selon la convention registre / espace de noms / dépôt / tag, et la **publier** dans le registre privé de l'usine.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). Docker est installé sur `bootstrap`.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab (portées `read_registry` et `write_registry` comprises).
* **Branche de départ :** `pratique-3.1-depart` : l'API n'y a pas encore de Dockerfile.
* **Accès Internet :** la construction télécharge les bibliothèques Java (Maven) : comptez quelques minutes la première fois.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**. Il précise aussi le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365/infra$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

L'infrastructure se recrée depuis le code (Atelier 02). Mais l'application, elle, s'installe encore à la main : Java 21 chez Léa, Java 17 sur le serveur de recette, et un bug que personne ne reproduit. Chaque nouvel environnement demande deux heures d'installation.

L'équipe décide de livrer Padel365 sous forme d'**images** : un modèle en lecture seule qui contient le code, ses dépendances et son environnement d'exécution. La même image servira du poste du développeur à la production.

```text
Dockerfile ──docker build──► image ──docker push──► registre de l'usine ──docker run / Kubernetes──► conteneurs
(la recette)                (le modèle)            (stockage, distribution)                         (les instances)
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* **C'est vous qui écrivez** le Dockerfile : un tableau vous dit ce qu'il faut obtenir, les encadrés **« Indice »** (repliés) vous aident par paliers. Cherchez d'abord.
* Pour modifier un fichier sur `bootstrap` : `micro fichier`, puis `Ctrl+S` pour enregistrer, `Ctrl+Q` pour quitter. Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, placez-vous sur la branche de départ et constatez que l'API n'a pas encore de Dockerfile.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare le terminal pour cet atelier (Padel365 à jour, sur la branche de départ)
atelier 03
# Liste le dossier de l'API (fichiers cachés compris)
ls -a api
```

Le dossier `api` ne contient que `Dockerfile.simple`, `pom.xml` et `src` : le Dockerfile multi-stage reste à écrire.

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 03</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Elle place le dépôt sur la branche de départ `pratique-3.1-depart`, à jour.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

---

## Exercice 1 : Ouvrir le capot de Docker

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `docker` n'est qu'un **client** : il envoie des requêtes (API REST) au démon `dockerd`, qui délègue à `containerd`, qui lance chaque conteneur avec `runc`.
* Un conteneur n'est pas une petite machine : c'est un **processus** de la machine hôte, isolé et limité.
* C'est `containerd` que Kubernetes utilise directement sur les nœuds du cluster : les **mêmes images** y fonctionnent, sans `dockerd`.

</div>

**À faire :** observez le client et le serveur, puis retrouvez un conteneur en marche parmi les processus de la machine.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Deux blocs : Client (la commande docker) et Server (le démon, avec containerd et runc)
docker version
# Lance un conteneur Nginx qui attend
docker run -d --name capot nginx:1.27-alpine
# Les processus de bootstrap qui s'appellent nginx
ps -e | grep nginx
# Nettoie
docker rm -f capot
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans `docker version`, quels composants le bloc `Server` cite-t-il, en plus du moteur Docker ?
2. Le serveur `nginx` tourne **dans** le conteneur. Apparaît-il quand même dans la liste des processus de `bootstrap` ? Qu'en concluez-vous sur ce qu'est un conteneur ?
3. Les nœuds du cluster (module 3) n'ont pas de démon Docker. Pourquoi peuvent-ils quand même exécuter les images construites ici ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : question 2</strong></summary>

`ps -e` liste **tous** les processus de la machine, un par ligne : le numéro, le terminal (`?` : aucun), le temps de calcul, puis le nom. Comptez les lignes `nginx` : un processus principal et ses processus de travail. Relisez ensuite le bandeau de la diapo « Architecture de Docker » : « Un conteneur n'est pas une petite machine… ».

</details>

<details class="tip" markdown>
<summary><strong>Indice : question 3</strong></summary>

Relisez le cadre « Ce que vous allez comprendre » : quel composant Kubernetes utilise-t-il directement sur ses nœuds ? Et une image construite ici suit un format standard, nommé par trois lettres que la diapo du cours cite (O… C… I…).

</details>

---

## Exercice 2 : Écrire le Dockerfile de l'API

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un Dockerfile **traduit** en instructions ce que l'équipe de développement fait pour construire, puis lancer l'application.
* **Construire** et **exécuter** demandent des outils différents : le **multi-stage** construit dans une étape et ne livre que le résultat.

</div>

### Étape 1 : Comprendre l'application

Pas besoin de savoir programmer en Java : voici ce qu'il faut savoir de l'API pour la mettre en conteneur.

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Fiche de l'application : API Padel365</strong></p>

```text
 CE QUE L'ÉQUIPE ÉCRIT          CE QUI LE FABRIQUE         CE QUI EST LIVRÉ          CE QUI LE FAIT TOURNER
 code source (.java)  ───────►  Maven + JDK      ───────►  padel365-api.jar  ──────► JRE  (java -jar …)
 + pom.xml                      télécharge les             un seul fichier           l'API écoute
   (liste des bibliothèques)    bibliothèques, compile     qui contient tout         sur le port 8080
```

| Question | Réponse de l'équipe de développement |
| :--- | :--- |
| Pour **construire** | Java 21 (JDK) et Maven 3.9 : image `maven:3.9-eclipse-temurin-21` |
| Commande de construction, dans le dossier `api` | `mvn -B -q package -DskipTests` |
| Fichier produit | `target/padel365-api.jar` |
| Pour **exécuter** | un JRE Java 21 suffit : image `eclipse-temurin:21-jre-alpine` |
| Commande de lancement | `java -jar padel365-api.jar` |
| Port d'écoute | `8080` |

En une image : **Maven et le JDK sont la cuisine, le JAR est le plat, le JRE est le micro-ondes.** On ne livre au client que le plat et le micro-ondes.

</div>

### Étape 2 : Construire le contre-exemple en une seule étape

L'équipe a déjà écrit `api/Dockerfile.simple`, en **une seule étape** : il construit et lance l'application dans la même image.

**À faire :** affichez-le, puis construisez-le. La construction prend deux à trois minutes : répondez aux questions ci-dessous pendant qu'elle défile.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Affiche le Dockerfile en une seule étape
cat api/Dockerfile.simple
# Construit l'image padel365/api:simple
#   -f : le Dockerfile à utiliser ; -t : le nom de l'image ; api : le dossier du code, que Docker lit pour construire (le « contexte »)
docker build -f api/Dockerfile.simple -t padel365/api:simple api
```

Résultat attendu : la dernière ligne indique `naming to docker.io/padel365/api:simple` ; le terminal vous rend la main.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelle différence entre `RUN` et `CMD` : quand chacune s'exécute-t-elle ?
2. Quelles lignes de `Dockerfile.simple` ne servent qu'à **construire** ? Seront-elles utiles en production ?

</div>

### Étape 3 : Écrire le Dockerfile multi-stage

**À faire :** ouvrez `api/.dockerignore`, fourni avec la branche (`micro api/.dockerignore`, puis `Ctrl+Q`). Retrouvez les lignes qui excluent du contexte de construction : le dossier `target`, les métadonnées Git (`.git`), le fichier de secrets `.env`, et tous les Dockerfile du dossier.

<details class="tip" markdown>
<summary><strong>Indice : les motifs</strong></summary>

Un motif par ligne, comme dans un `.gitignore` : un nom (`.env`), un dossier, ou un joker `*` (`Dockerfile*`). Les lignes `.idea`, `*.iml` et `.vscode` écartent les fichiers des éditeurs.

</details>

**À faire :** créez `api/Dockerfile` (`micro api/Dockerfile`), collez-y le squelette ci-dessous, puis remplacez chaque `???` et chaque ligne `# À ÉCRIRE` par **une instruction** Docker.

```dockerfile
# --- Étape 1 : construction (la cuisine : Maven + JDK) ---
FROM ??? AS build
WORKDIR /src
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q package -DskipTests

# --- Étape 2 : exécution (le plat : JRE + JAR, utilisateur non root) ---
FROM ???
WORKDIR /app
RUN addgroup -S -g 10001 app && adduser -S -u 10001 -G app app
# À ÉCRIRE : copier le JAR fabriqué par l'étape « build » dans l'image, sous le nom app.jar
# À ÉCRIRE : faire tourner la suite sous l'utilisateur d'UID 10001
# À ÉCRIRE : documenter le port d'écoute de l'application
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1:8080/actuator/health || exit 1
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]
```

| À compléter | Où trouver la réponse | La ligne a cette forme |
| :--- | :--- | :--- |
| `FROM ???` de la construction | la même image que `Dockerfile.simple` (sa première ligne), et la fiche, ligne « Pour construire » | `FROM <image> AS build` |
| `FROM ???` de l'exécution | la fiche dit « un JRE suffit » : `eclipse-temurin:21-jre-alpine` (JRE Java 21 seul, sur Alpine Linux, une base légère) | `FROM <image>` |
| Copier le JAR | la fiche donne le fichier produit ; l'étape `build` travaille dans `/src` : le JAR y est donc à `/src/target/padel365-api.jar` | `COPY --from=build <chemin du JAR> app.jar` |
| Changer d'utilisateur | l'UID est sur la ligne `addgroup … adduser` (le nombre après `-u`) | `USER <UID>` |
| Documenter le port | la fiche, ligne « Port d'écoute » ; `Dockerfile.simple` le fait déjà | `EXPOSE <port>` |

<details class="tip" markdown>
<summary><strong>Indice : copier depuis une autre étape</strong></summary>

`COPY --from=<nom de l'étape> <chemin dans l'étape> <nom dans l'image>`. Le nom de l'étape est celui écrit après `AS` : ici `build`. Le dernier mot, `app.jar`, est le nom que lit la ligne `ENTRYPOINT`.

</details>

<details class="tip" markdown>
<summary><strong>Indice : changer d'utilisateur</strong></summary>

`USER` suivi de l'UID, un nombre et non le nom `app` : Kubernetes pourra ainsi vérifier que le conteneur ne tourne pas en root. Toutes les lignes qui suivent `USER`, et le conteneur lui-même, tournent sous cet utilisateur.

</details>

<details class="tip" markdown>
<summary><strong>Indice : à quoi servent les lignes déjà écrites ?</strong></summary>

* `COPY pom.xml .` puis `dependency:go-offline`, **avant** `COPY src` : les bibliothèques sont téléchargées dans une couche à part, gardée en cache tant que `pom.xml` ne change pas. Vous le vérifierez à l'exercice 3.
* `addgroup … adduser …` crée l'utilisateur `app`, d'UID `10001`.
* `HEALTHCHECK` demande toutes les 30 secondes à l'API si elle va bien : Docker, puis Compose, affichent alors `healthy`. L'adresse est `127.0.0.1` et non `localhost` : dans une image Alpine, `localhost` peut désigner l'adresse IPv6 `::1`, sur laquelle le serveur n'écoute pas.
* `-XX:MaxRAMPercentage=75` limite Java à 75 % de la mémoire donnée au conteneur.

</details>

<details class="tip" markdown>
<summary><strong>Réponse : les cinq lignes (en dernier recours)</strong></summary>

```dockerfile
FROM maven:3.9-eclipse-temurin-21 AS build
FROM eclipse-temurin:21-jre-alpine
COPY --from=build /src/target/padel365-api.jar app.jar
USER 10001
EXPOSE 8080
```

</details>

### Étape 4 : Construire et comparer

**À faire :** construisez votre Dockerfile sous le nom `padel365/api:dev`, (commande de l'étape 2, sans `-f`). Si la construction échoue, le message indique la ligne en cause : corrigez, puis relancez.

**À faire :** comparez les deux images.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Liste les images du dépôt padel365/api, avec leur taille
docker images padel365/api
# L'utilisateur prévu par l'image simple : aucune ligne affichée = aucun utilisateur prévu = root, l'administrateur
docker inspect padel365/api:simple | grep User
# L'utilisateur prévu par l'image dev
docker inspect padel365/api:dev | grep User
# Les couches de l'image dev, avec la taille de chacune
docker history padel365/api:dev
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

```text
REPOSITORY     TAG      SIZE
padel365/api   dev      ≈ 400MB
padel365/api   simple   ≈ 1.1GB

            "User": "10001",
```

La commande sur `simple` n'affiche rien : l'image ne prévoit aucun utilisateur, le programme tourne en root. Celle sur `dev` affiche `10001`.

`docker history` ne montre ni Maven ni les sources : seulement le JRE, l'utilisateur `app` et `app.jar`.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel rapport de taille entre les deux images ? Qu'est-ce que le multi-stage a laissé dans la « cuisine » ?
2. Sous quel utilisateur tourne chaque image ? Pourquoi est-ce important si l'application est compromise ?
3. Une image beaucoup plus petite : qu'est-ce que cela change pour le registre, pour le déploiement sur dix nœuds, pour la surface d'attaque ?

</div>

---

## Exercice 3 : Le cache de construction

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Chaque instruction produit une **couche** ; Docker réutilise une couche (`CACHED`) tant que rien de ce qui la précède n'a changé.
* L'**ordre** du Dockerfile décide de la vitesse des constructions suivantes : ce qui change rarement d'abord.

</div>

**À faire :** modifiez une ligne de code Java sans toucher au `pom.xml`, puis reconstruisez en affichant le détail des étapes.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Modifiez un commentaire du code Java : « quelle version tourne » devient « quelle version de Padel365 tourne » (Ctrl+S, Ctrl+Q)
micro api/src/main/java/fr/padel365/version/VersionController.java
# Reconstruit l'image (-t : son nom ; api : le dossier du code, le « contexte »)
# Repérez les étapes marquées CACHED ; la ligne [+] Building …s, en haut, donne la durée totale
docker build -t padel365/api:dev api
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

`WORKDIR /src`, `COPY pom.xml .` et `RUN mvn -B -q dependency:go-offline` sont `CACHED` ; `COPY src ./src` et `RUN mvn -B -q package` sont rejouées. La ligne `[+] Building …s` affiche une fraction du temps de la première construction.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi `COPY src ./src` est-elle rejouée, et pas `dependency:go-offline` ?
2. Si le Dockerfile copiait tout le dossier (`COPY . .`) **avant** de télécharger les bibliothèques, que se passerait-il à chaque modification de code ? Quel effet sur une chaîne CI qui construit cinquante fois par jour ?

</div>

---

## Exercice 4 : Nommer et publier l'image

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Le nom complet d'une image dit **où** elle est rangée : `registre/espace-de-noms/dépôt:tag`. Sans registre, c'est Docker Hub qui est sous-entendu.
* Un registre privé exige une **authentification** ; un tag est une étiquette **mobile**, un *digest* (`sha256:…`) est l'empreinte **immuable** du contenu.

</div>

### Étape 1 : Lire un nom d'image

**À faire :** affichez le nom complet, tel que Docker le comprend, d'une image dont vous n'avez donné que le nom court.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Redemande l'image nginx de l'exercice 1 : déjà là, rien n'est téléchargé,
# mais Docker affiche son empreinte (ligne Digest) et son nom complet (dernière ligne)
docker pull nginx:1.27-alpine
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

```text
1.27-alpine: Pulling from library/nginx
Digest: sha256:…
Status: Image is up to date for nginx:1.27-alpine
docker.io/library/nginx:1.27-alpine
```

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans la dernière ligne, `docker.io/library/nginx:1.27-alpine`, quels sont le registre, l'espace de noms, le dépôt et le tag ? Pourquoi n'avez-vous rien écrit de tout cela ?
2. Quelle différence entre `nginx:1.27-alpine` et `nginx@sha256:…` (la valeur de la ligne `Digest`) si l'éditeur republie un correctif sous le même tag ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : questions 1 et 2</strong></summary>

* Question 1 : un nom complet se lit `registre/espace-de-noms/dépôt`. Quand on n'écrit que `nginx`, Docker complète avec ses valeurs par défaut : le registre `docker.io` et l'espace `library`.
* Question 2 : un tag est une étiquette qu'on peut déplacer ; le `sha256` est l'empreinte du contenu exact.

</details>

### Étape 2 : Publier dans le registre de l'usine

**À faire :** connectez-vous au registre, donnez à votre image son nom dans le registre avec votre prénom comme tag, puis publiez-la.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Se connecte au registre de l'usine (identifiant GitLab, puis jeton comme mot de passe)
docker login $REGISTRE
# Donne à l'image son nom dans le registre : <registre>/<groupe>/<projet>/<image>:<tag>
docker tag padel365/api:dev $REGISTRE/padel365/padel365/api:<prenom>
# Envoie l'image : seules les couches absentes du registre sont transférées
docker push $REGISTRE/padel365/padel365/api:<prenom>
```

**À faire :** dans GitLab, ouvrez le projet `padel365/padel365` → **Deploy** → **Container Registry** → `api` et retrouvez votre tag.

![Registre GitLab, dépôt api : le tag lea publié par une stagiaire, à côté des tags 1.4.0 et 1.4.1 et des tags de commit publiés par la CI](img/atelier03-gitlab-registre-tag.png)

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Plusieurs lignes de `docker push` affichent `Layer already exists`. Pourquoi ? Qu'est-ce que cela économise ?
2. Pourquoi ne publie-t-on jamais une image de production sous le tag `latest` ?
3. Docker a enregistré votre jeton dans `~/.docker/config.json` (`cat ~/.docker/config.json`). Est-il chiffré ? Quelle précaution en tirer sur un poste partagé ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : analyser les vulnérabilités de l'image</strong></summary>

Trivy, installé sur `bootstrap`, compare les paquets d'une image à une base de vulnérabilités connues (CVE).

```bash
# Nombre de vulnérabilités hautes et critiques des paquets du système de chaque image (la première exécution télécharge la base)
trivy image --severity HIGH,CRITICAL --quiet --pkg-types os --table-mode summary padel365/api:simple
trivy image --severity HIGH,CRITICAL --quiet --pkg-types os --table-mode summary padel365/api:dev
```

Comparez la colonne `Vulnerabilities` : moins de paquets, moins de vulnérabilités. Dans une chaîne CI, ce scan bloque la publication d'une image dangereuse.

</details>

---

## À retenir

* `docker` est un client ; le démon `dockerd` délègue à **containerd**, qui lance chaque conteneur avec **runc** (standard **OCI**). Kubernetes parle directement à containerd : les mêmes images y tournent.
* Un Dockerfile **multi-stage** construit dans une étape et ne livre que le résultat : une image trois fois plus petite, sans outils de construction, sous un utilisateur **non root**.
* L'**ordre** des instructions fait le cache : les dépendances d'abord, le code ensuite.
* Le nom d'une image dit où elle est rangée (`registre/espace/dépôt:tag`) ; un tag est mobile, un **digest** est immuable ; jamais de `latest` en production.
* Un registre privé exige une authentification ; `docker push` ne transfère que les couches manquantes.

L'API est maintenant une image. Mais Padel365, ce sont trois composants qui doivent se trouver, partager un réseau et garder leurs données : l'Atelier 04 les relie par un **réseau**, persiste la base dans un **volume**, puis décrit le tout avec **Docker Compose**.

---

## Critères de Validation (Checklist)

- [ ] Vous savez nommer les composants de la chaîne `docker` → `dockerd` → `containerd` → `runc`, et dire lequel Kubernetes utilise.
- [ ] `docker images padel365/api` montre l'image `dev` nettement plus petite que l'image `simple`.
- [ ] `docker inspect padel365/api:dev | grep User` affiche `"User": "10001"`.
- [ ] La reconstruction après modification du seul code Java montre `dependency:go-offline` en `CACHED`.
- [ ] Votre image `api:<prenom>` apparaît dans le Container Registry du projet `padel365/padel365`.

---

👉 Rendez-vous à l'[Atelier 04 : Réseau, stockage et Docker Compose](../04-Reseau-Stockage-Compose/README.md).
