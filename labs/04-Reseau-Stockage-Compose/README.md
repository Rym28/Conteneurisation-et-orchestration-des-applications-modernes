# Atelier 04 : Réseau, stockage et Docker Compose

### Objectifs Pédagogiques :
* **Distinguer** les réseaux Docker (`bridge` par défaut, réseau personnalisé, `host`, `none`) et **constater** que seul un réseau personnalisé résout les conteneurs par leur nom.
* **Relier** à la main l'API Padel365 et sa base par un réseau, et **publier** un seul port vers l'extérieur.
* **Prouver** que les données survivent au conteneur grâce à un **volume**, et situer *bind mount* et `tmpfs`.
* **Décrire** l'application complète dans `compose.yaml`, la **lancer** en une commande, et **identifier** la limite de Compose : un seul hôte.

> Programme MG918 : chapitre 2 « Conteneurs » (gestion du réseau et du stockage ; automatisation avec Docker Compose ; reproductibilité) · Objectif « Comprendre les principes fondamentaux de la conteneurisation »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). Docker et `jq` sont installés sur `bootstrap`.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab.
* **Branche de départ :** `pratique-3.1-depart`, dont `compose.yaml` ne décrit que la base. Le Dockerfile de l'API est repris de `main` à l'étape 0 : cet atelier ne dépend pas de l'Atelier 03.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**. Il précise aussi le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365/infra$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

À l'Atelier 03, l'API Padel365 est devenue une image. Mais une API seule ne sert à rien : elle doit joindre sa base PostgreSQL, la base doit garder ses données quand son conteneur est remplacé, et le frontend doit joindre l'API. Et il faut que **tout l'environnement** se lance en une commande sur le poste de n'importe quel développeur.

```text
compose.yaml ── web (Nginx, port 8080) ──/api──► api (Spring Boot, port 8081) ──► db (PostgreSQL)
                                                                                   └─ volume pgdata
                 réseau créé par Compose : chaque service est joignable par son nom
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses.
* Une commande déjà vue (Ateliers 02 et 03) n'est plus donnée : retrouvez-la, ou ouvrez l'**indice**.
* Pour modifier un fichier sur `bootstrap` : `micro fichier`, `Ctrl+S` pour enregistrer, `Ctrl+Q` pour quitter.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, placez-vous sur la branche de départ, reprenez le Dockerfile de l'API depuis `main` et téléchargez l'image de l'API publiée par le formateur.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare le terminal pour cet atelier (branche de départ, Dockerfile de l'API repris de main)
atelier 04
# Se connecte au registre (identifiant GitLab, puis jeton)
docker login $REGISTRE
# Télécharge l'image de l'API 1.4.0
docker pull $REGISTRE/padel365/padel365/api:1.4.0
```

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 04</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Elle place le dépôt sur la branche de départ `pratique-3.1-depart`, à jour.
4. Elle reprend de `main` le Dockerfile corrigé de l'API (`api/Dockerfile`, `api/.dockerignore`) : l'Atelier 03 n'est pas nécessaire.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Supprime les conteneurs créés à la main (une erreur « No such container » est sans importance)
docker rm -f db api test
# Supprime le réseau créé à la main
docker network rm padel-net
# Supprime le volume créé à la main
docker volume rm pgdata
# Se place dans le dépôt
cd ~/padel365
# Arrête l'application Compose et supprime son volume
docker compose down -v
```

</details>

---

## Exercice 1 : Les réseaux Docker

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Sur le réseau `bridge` **par défaut**, les conteneurs ne se connaissent que par leur adresse IP, qui change à chaque recréation.
* Un réseau **personnalisé** apporte un DNS interne : chaque conteneur y est joignable **par son nom**.

</div>

### Étape 1 : Le réseau par défaut

**À faire :** lancez une base sur le réseau par défaut, puis essayez de la joindre par son nom depuis un second conteneur.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Liste les réseaux existants : bridge, host, none
docker network ls
# Lance une base sur le réseau par défaut
docker run -d --name db -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Depuis un conteneur jetable, tente de joindre la base par son nom
docker run --rm postgres:17-alpine pg_isready -h db -t 3
# Adresse IP de la base sur le réseau par défaut
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db
```

**À faire :** refaites le test `pg_isready` en remplaçant `db` par l'adresse IP affichée, puis supprimez la base.

<details class="tip" markdown>
<summary><strong>Indice : « no response », puis le test par l'adresse</strong></summary>

* `db:5432 - no response` est normal : sur le réseau par défaut, Docker ne trouve pas les conteneurs par leur nom.
* Même commande `pg_isready`, avec `-h` suivi de l'adresse affichée (par exemple `172.17.0.2`) : la réponse attendue est `accepting connections`.
* Pour supprimer la base : `docker rm -f db`.

</details>

### Étape 2 : Un réseau personnalisé

**À faire :** créez le réseau `padel-net`, relancez la base dessus, et testez de nouveau par le nom, depuis ce réseau.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Crée un réseau bridge personnalisé
docker network create padel-net
# Relance la base, cette fois sur padel-net
docker run -d --name db --network padel-net -e POSTGRES_DB=padel365 -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Teste par le nom, depuis un conteneur jetable branché sur le même réseau
docker run --rm --network padel-net postgres:17-alpine pg_isready -h db -t 3
# Un conteneur sans aucun réseau ne voit que sa boucle locale
docker run --rm --network none alpine:3.21 ip -o addr
```

<details class="tip" markdown>
<summary><strong>Indice : « db » existe déjà</strong></summary>

Un nom de conteneur est unique : supprimez d'abord l'ancien `db` avec `docker rm -f db`.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Sur le réseau par défaut, `pg_isready -h db` a-t-il réussi ? Et avec l'adresse IP ? Pourquoi ne faut-il jamais écrire une adresse IP de conteneur dans une configuration ?
2. Sur `padel-net`, que répond `pg_isready -h db` ? Quel composant a résolu le nom ?
3. Le réseau `host` partage la pile réseau de l'hôte. Quel avantage, quel risque ? Dans quel cas utiliser `none` ?

</div>

---

## Exercice 2 : Relier l'API à sa base, à la main

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* L'adresse de la base n'est pas écrite dans l'image : on la donne au lancement du conteneur (`-e SPRING_DATASOURCE_URL=…`). La même image peut donc servir avec n'importe quelle base (facteur 3 des 12 facteurs, vus en cours).
* Publier un port (`-p`) ouvre **une porte** depuis l'hôte ; le reste du trafic reste privé au réseau.

</div>

**À faire :** lancez l'API publiée par le formateur sur `padel-net`, en lui donnant l'adresse de la base **par son nom** et le mot de passe, et en publiant son port 8080 sur le port 8081 de `bootstrap`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Lance l'API sur padel-net ; seul son port est publié vers bootstrap
docker run -d --name api --network padel-net -p 8081:8080 \
  -e SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/padel365 \
  -e SPRING_DATASOURCE_PASSWORD=atelier \
  $REGISTRE/padel365/padel365/api:1.4.0
# Suit le journal jusqu'à « Started Padel365Application » (Ctrl+C pour quitter le suivi)
docker logs -f api
```

**À faire :** interrogez l'API depuis `bootstrap`, vérifiez son utilisateur, puis vérifiez si le port de la base est publié sur `bootstrap`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le classement, calculé par l'API à partir de la base
curl -s localhost:8081/api/classement
# Utilisateur du processus de l'API
docker exec api id -u
# Le port de la base est-il publié sur bootstrap ? (aucun -p sur la base)
timeout 3 bash -c 'echo > /dev/tcp/127.0.0.1/5432'
# Code de retour : 0 = port publié, autre valeur = la base n'est pas exposée
echo $?
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. D'où viennent les joueurs du classement, alors que vous n'avez rien inséré ?
2. Pourquoi le port de la base n'est-il pas publié sur `bootstrap`, alors que l'API la joint ? Est-ce un défaut ou une qualité ?
3. Combien de paramètres avez-vous dû taper pour lancer seulement deux conteneurs ? Qu'en serait-il avec dix ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : d'où viennent les joueurs ?</strong></summary>

Relisez le début du journal de l'API : `docker logs api | grep -i migrat`. Les lignes affichées montrent ce que l'API a fait dans la base à son démarrage.

</details>

---

## Exercice 3 : Où vivent les données ?

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Ce qu'un conteneur écrit hors volume va dans sa **couche inscriptible**, qui disparaît avec lui (facteur 9 : jetable).
* Un **volume**, géré par Docker, survit au conteneur ; un *bind mount* monte un dossier de l'hôte ; un `tmpfs` vit en mémoire.

</div>

### Étape 1 : Perdre ses données

**À faire :** enregistrez un match, recréez le conteneur `db` (sans volume), puis comptez les matchs.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Enregistre un match par l'API
curl -s -X POST localhost:8081/api/matchs -H 'Content-Type: application/json' \
  -d "{\"joueLe\":\"2026-01-10\",\"lieu\":\"Atelier 04\",\"joueurA1\":1,\"joueurA2\":2,\"joueurB1\":3,\"joueurB2\":4,\"score\":\"6-4 6-3\"}"
# Compte les matchs : 12 de démonstration + le vôtre
curl -s localhost:8081/api/matchs | jq length
# Supprime la base, puis la recrée avec la même commande qu'à l'exercice 1
docker rm -f db
docker run -d --name db --network padel-net -e POSTGRES_DB=padel365 -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Redémarre l'API pour qu'elle recrée le schéma dans la nouvelle base
docker restart api
# Laisse 25 secondes à l'API pour démarrer
sleep 25
# Recompte les matchs
curl -s localhost:8081/api/matchs | jq length
```

### Étape 2 : Garder ses données

**À faire :** recommencez avec un **volume** nommé `pgdata` monté sur `/var/lib/postgresql/data` : créez le volume, recréez `db` avec `-v`, redémarrez l'API, enregistrez un match, puis supprimez et recréez `db` **avec le même volume**. Le match doit survivre.

<details class="tip" markdown>
<summary><strong>Indice : les commandes</strong></summary>

`docker volume create pgdata`, puis la commande `docker run … postgres:17-alpine` de l'étape 1 avec l'option `-v pgdata:/var/lib/postgresql/data`. Après chaque recréation de `db` : `docker restart api`, puis attendre une vingtaine de secondes.

</details>

**À faire :** regardez où Docker range réellement ce volume sur `bootstrap`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Fiche du volume : la ligne Mountpoint donne son emplacement sur le disque de l'hôte
docker volume inspect pgdata
# Les fichiers de PostgreSQL, vus depuis l'hôte (le Mountpoint affiché)
sudo ls /var/lib/docker/volumes/pgdata/_data
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de matchs après la recréation **sans** volume ? **Avec** volume ? Expliquez.
2. Un *bind mount* (`-v ./src:/app/src`) monte un dossier de l'hôte. Pourquoi est-il pratique en développement et déconseillé en production ?
3. Pour la base de production de Padel365, un volume sur un seul serveur suffit-il ? Quelle alternative le module 1 a-t-il présentée ?

</div>

**À faire :** nettoyez : supprimez les conteneurs `db` et `api`, le réseau `padel-net` et le volume `pgdata`.

---

## Exercice 4 : Tout décrire avec Docker Compose

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `compose.yaml` décrit, de façon **déclarative** et versionnée, tout ce que vous avez tapé à la main : services, volumes, variables, ordre de démarrage. Le réseau, Compose le crée tout seul.
* Compose pilote **un seul hôte** : ni répartition sur plusieurs machines, ni haute disponibilité.

</div>

### Étape 1 : Compléter `compose.yaml`

**À faire :** lisez le `compose.yaml` de départ et créez le fichier `.env`, jamais versionné, qui porte le mot de passe de la base.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le compose.yaml de départ : seul le service db est décrit
cat compose.yaml
# Le modèle du fichier d'environnement
cat .env.example
# Sa copie locale (ignorée par Git)
cp .env.example .env
```

**À faire :** ouvrez `compose.yaml` et collez le squelette ci-dessous **entre** le service `db` et la clé `volumes:`, en gardant l'indentation (deux espaces avant `api:` et `web:`). Remplacez ensuite chaque `???`.

```yaml
  api:
    build: ???
    image: ???
    depends_on:
      ???: { condition: ??? }
    environment:
      SPRING_DATASOURCE_URL: jdbc:postgresql://db:5432/padel365
      SPRING_DATASOURCE_USERNAME: postgres
      SPRING_DATASOURCE_PASSWORD: ${DB_PASSWORD}
      GIT_COMMIT: ${GIT_COMMIT:-local}
    ports:
      - "???:???"

  web:
    build: ???
    image: ???
    depends_on: [???]
    environment:
      API_URL: ???
    ports:
      - "???:???"
```

| Service | Ce qu'il faut obtenir |
| :--- | :--- |
| `api` | construit depuis `./api`, image `padel365/api:dev` ; démarre quand `db` est **en bonne santé** ; port 8080 publié sur le port **8081** de `bootstrap` |
| `web` | construit depuis `./web`, image `padel365/web:dev` ; dépend de `api` ; `API_URL` = l'adresse de l'API **vue depuis le conteneur `web`** ; port 8080 publié sur le port **8080** |

<details class="tip" markdown>
<summary><strong>Indice : la santé de db et l'adresse de l'API</strong></summary>

* `db` déclare un `healthcheck` : la condition qui attend qu'il réussisse s'appelle `service_healthy`.
* Depuis `web`, l'API s'appelle par son **nom de service** et son port **dans le conteneur** : `http://<service>:<port>`.

</details>

<details class="tip" markdown>
<summary><strong>Indice : vérifier sans lancer</strong></summary>

`docker compose config` affiche le fichier tel que Compose le comprend, ou l'erreur et sa ligne.

</details>

### Étape 2 : Lancer l'application

**À faire :** lancez l'application complète en passant le commit Git à l'API, puis vérifiez l'état des services et interrogez l'API **à travers le frontend**.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le commit courant, en abrégé : il sera écrit dans l'image de l'API
git rev-parse --short HEAD
# Construit les images manquantes et lance db, api et web (remplacez <commit> par la valeur affichée)
GIT_COMMIT=<commit> docker compose up -d --build
# État des services (relancez tant que l'API est en « health: starting »)
docker compose ps
# L'API, à travers le frontend (port 8080) : version et commit
curl -s localhost:8080/api/version
# Le réseau créé par Compose
docker network ls --filter name=padel365
# Le volume créé par Compose
docker volume ls --filter name=padel365
```

La première construction du frontend prend une à deux minutes.

![Padel365 servie par Compose : le frontend affiche le classement calculé par l'API à partir de la base](img/atelier04-padel365-compose.png)

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. La requête `/api/version` arrive sur le port 8080, celui du **frontend**. Qui la relaie jusqu'à l'API ?
2. Quel réseau Compose a-t-il créé ? Personne ne l'a déclaré : d'où vient-il ? Et pourquoi le volume s'appelle-t-il `padel365_pgdata`, et pas `pgdata` comme dans le fichier ?
3. Quelles valeurs de `compose.yaml` et de `.env` changeraient entre la recette et la production ?

</div>

### Étape 3 : Persistance, puis limite de Compose

**À faire :** vérifiez qu'un match survit à `docker compose down` puis `up`, et disparaît avec `down -v`.

<details class="tip" markdown>
<summary><strong>Indice : les commandes</strong></summary>

La commande `curl -X POST` de l'exercice 3 sur le port 8080, `jq length` pour compter, puis `docker compose down`, `docker compose up -d`, et `sleep 25` avant de recompter. Pour les volumes : `docker compose down --help`.

</details>

**À faire :** essayez de lancer deux copies de l'API.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Demande deux instances du service api
docker compose up -d --scale api=2
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi `--scale api=2` échoue-t-il ? Que faudrait-il changer dans `compose.yaml` ?
2. Si `bootstrap` tombe, que devient Padel365 ? Qui relance les conteneurs sur une autre machine ?
3. Samedi, Padel365 passe à la télévision : dix fois plus de visiteurs. Qu'est-ce que Compose ne sait pas faire ?

</div>

**À faire :** arrêtez l'application et supprimez son volume.

---

## À retenir

* Sur un **réseau personnalisé**, les conteneurs se joignent **par leur nom** (DNS interne) ; jamais d'adresse IP de conteneur dans une configuration.
* Publier un port (`-p`) ouvre une seule porte depuis l'hôte : la base reste privée.
* La couche inscriptible d'un conteneur disparaît avec lui ; les données durables vont dans un **volume** (ou une base managée en production).
* `compose.yaml` décrit tout l'environnement de façon déclarative et versionnée ; les secrets restent dans `.env`, jamais dans Git.
* Compose pilote **un seul hôte** : ni redémarrage sur une autre machine, ni répartition de charge, ni mise à l'échelle réelle.

Padel365 se lance partout en une commande. Reste un geste manuel : construire et publier les images à chaque modification. L'Atelier 05 le confie à une **chaîne d'intégration continue**.

---

## Critères de Validation (Checklist)

- [ ] `pg_isready -h db` échouait sur le réseau par défaut et réussissait sur `padel-net`.
- [ ] `curl -s localhost:8081/api/classement` renvoyait le classement, et `docker exec api id -u` affichait `10001`.
- [ ] Un match enregistré survivait à la recréation de `db` **avec** le volume `pgdata`, pas sans.
- [ ] `docker compose ps` montrait `db`, `api` et `web` en `healthy`, et `/api/version` affichait votre commit.
- [ ] Vous savez expliquer pourquoi `--scale api=2` échoue et ce que Compose ne fait pas.

---

👉 Rendez-vous à l'[Atelier 05 : La CI construit et publie l'image](../05-CI-GitLab-Jenkins/1-GitLab-CI/README.md).
