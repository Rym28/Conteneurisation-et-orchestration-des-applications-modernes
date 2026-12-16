# Atelier 04 : Réseau, stockage et Docker Compose

### Objectifs Pédagogiques :
* **Distinguer** les réseaux Docker (`bridge` par défaut, réseau personnalisé, `host`, `none`) et **constater** que seul un réseau personnalisé résout les conteneurs par leur nom.
* **Relier** à la main l'API Padel365 et sa base par un réseau, et **publier** un seul port vers l'extérieur.
* **Prouver** que les données survivent au conteneur grâce à un **volume**, et situer *bind mount* et `tmpfs`.
* **Décrire** l'application complète dans `compose.yaml`, la **lancer** en une commande, et **identifier** la limite de Compose : un seul hôte.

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
* Toutes les commandes sont données : copiez-les. Si une étape tourne mal, relancez `atelier 04` : vous repartez de zéro, sans rien perdre d'autre.
* Pour modifier un fichier sur `bootstrap` : `micro fichier`, `Ctrl+S` pour enregistrer, `Ctrl+Q` pour quitter.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, préparez l'atelier, puis téléchargez l'image de l'API publiée par le formateur.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare l'atelier (branche de départ, ménage d'un essai précédent, adresse de Padel365)
atelier 04
# Se connecte au registre (identifiant GitLab, puis jeton) ; « Login Succeeded » attendu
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
5. Elle supprime ce qu'un essai précédent a laissé : conteneurs `db` et `api`, réseau `padel-net`, volumes, application Compose.
6. Elle affiche l'adresse où Padel365 s'ouvrira dans votre navigateur, à l'exercice 4.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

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
# Lance une base sur le réseau par défaut
docker run -d --name db -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Depuis un petit conteneur jetable (alpine), envoie un seul « ping » à la base, par son nom
docker run --rm alpine:3.21 ping -c 1 db
# Supprime la base : elle sera recréée sur un autre réseau
docker rm -f db
```

`ping: bad address 'db'` est le résultat attendu : sur le réseau par défaut, Docker ne trouve pas les conteneurs par leur nom.

### Étape 2 : Un réseau personnalisé

**À faire :** créez le réseau `padel-net`, relancez la base dessus, et testez de nouveau par le nom, depuis ce réseau.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Crée un réseau bridge personnalisé
docker network create padel-net
# Relance la base, cette fois sur padel-net
docker run -d --name db --network padel-net -e POSTGRES_DB=padel365 -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Même ping par le nom, depuis un conteneur jetable branché sur le même réseau
docker run --rm --network padel-net alpine:3.21 ping -c 1 db
# Même essai depuis un conteneur sans aucun réseau, vers Internet cette fois (8.8.8.8)
docker run --rm --network none alpine:3.21 ping -c 1 8.8.8.8
```

Résultats attendus : sur `padel-net`, `1 packets received` (la base répond) ; sans réseau, `Network unreachable`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Sur le réseau par défaut, `ping -c 1 db` a-t-il réussi ? On pourrait viser la base par son adresse IP : pourquoi ne faut-il jamais écrire une adresse IP de conteneur dans une configuration ?
2. Sur `padel-net`, que répond `ping -c 1 db` ? Quelle adresse s'affiche, et quel composant a traduit le nom en adresse ?
3. Le réseau `host` partage la pile réseau de l'hôte. Quel avantage, quel risque ? Dans quel cas utiliser `none` ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : questions 1 et 3</strong></summary>

* Question 1 : relisez le cadre « Ce que vous allez comprendre » ; que devient l'adresse d'un conteneur supprimé puis recréé ?
* Question 3 : avec `host`, le conteneur utilise directement les ports de la machine (pas de `-p`) ; avec `none`, il ne joint rien, pas même Internet, comme l'a montré la dernière commande.

</details>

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
# Suit le journal jusqu'à « Started Padel365Application », environ 20 secondes (Ctrl+C pour quitter le suivi)
docker logs -f api
```

**À faire :** interrogez l'API depuis `bootstrap`, vérifiez son utilisateur, puis regardez la colonne `PORTS` de `docker ps` : l'API a `0.0.0.0:8081->8080/tcp` (publié sur `bootstrap`), la base seulement `5432/tcp`, sans flèche (pas publié).

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le classement, calculé par l'API à partir de la base
curl -s localhost:8081/api/classement
# Numéro de l'utilisateur qui fait tourner l'API (10001 : pas root)
docker exec api id -u
# Les conteneurs en marche : la colonne PORTS montre ce qui est publié sur bootstrap
docker ps
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. D'où viennent les joueurs du classement, alors que vous n'avez rien inséré ?
2. Pourquoi le port de la base n'est-il pas publié sur `bootstrap`, alors que l'API la joint ? Est-ce un défaut ou une qualité ?
3. Combien de paramètres avez-vous dû taper pour lancer seulement deux conteneurs ? Qu'en serait-il avec dix ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : d'où viennent les joueurs ?</strong></summary>

Affichez les lignes du journal de l'API qui parlent de « migration » : `docker logs api | grep -i migrat`. Elles montrent ce que l'API a écrit dans la base à son démarrage.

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
# Enregistre un match par l'API (une seule ligne, à copier en entier)
curl -s -X POST localhost:8081/api/matchs -H 'Content-Type: application/json' -d '{"joueLe":"2026-01-10","lieu":"Atelier 04","joueurA1":1,"joueurA2":2,"joueurB1":3,"joueurB2":4,"score":"6-4 6-3"}'
# Compte les matchs : 12 de démonstration + le vôtre = 13
curl -s localhost:8081/api/matchs | jq length
# Supprime la base, puis la recrée avec la même commande qu'à l'exercice 1
docker rm -f db
docker run -d --name db --network padel-net -e POSTGRES_DB=padel365 -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Redémarre l'API pour qu'elle remplisse la nouvelle base
docker restart api
# Attend 25 secondes, le temps que l'API démarre
sleep 25
# Recompte les matchs
curl -s localhost:8081/api/matchs | jq length
```

### Étape 2 : Garder ses données

**À faire :** recommencez avec un **volume** nommé `pgdata`, monté dans le dossier où PostgreSQL range ses fichiers (`/var/lib/postgresql/data`). Le match doit survivre à la recréation de `db`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Crée le volume
docker volume create pgdata
# Recrée la base, cette fois avec le volume (option -v volume:dossier)
docker rm -f db
docker run -d --name db --network padel-net -v pgdata:/var/lib/postgresql/data -e POSTGRES_DB=padel365 -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Redémarre l'API, attend qu'elle démarre, puis enregistre un match
docker restart api
sleep 25
curl -s -X POST localhost:8081/api/matchs -H 'Content-Type: application/json' -d '{"joueLe":"2026-01-10","lieu":"Atelier 04","joueurA1":1,"joueurA2":2,"joueurB1":3,"joueurB2":4,"score":"6-4 6-3"}'
# 13 matchs
curl -s localhost:8081/api/matchs | jq length
# Supprime et recrée la base, avec le même volume
docker rm -f db
docker run -d --name db --network padel-net -v pgdata:/var/lib/postgresql/data -e POSTGRES_DB=padel365 -e POSTGRES_PASSWORD=atelier postgres:17-alpine
# Redémarre l'API, attend, puis recompte
docker restart api
sleep 25
curl -s localhost:8081/api/matchs | jq length
```

<details class="tip" markdown>
<summary><strong>Pour aller plus loin (facultatif) : où Docker range-t-il ce volume ?</strong></summary>

`docker volume inspect pgdata` : la ligne `Mountpoint` donne son emplacement sur le disque de `bootstrap`. Puis `sudo ls /var/lib/docker/volumes/pgdata/_data` montre les fichiers de PostgreSQL, vus depuis l'hôte.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de matchs après la recréation **sans** volume ? **Avec** volume ? Expliquez.
2. Un *bind mount* (`-v ./src:/app/src`) monte un dossier de l'hôte. Pourquoi est-il pratique en développement et déconseillé en production ?
3. Pour la base de production de Padel365, un volume sur un seul serveur suffit-il ? Quelle alternative le module 1 a-t-il présentée ?

</div>

**À faire :** faites le ménage avant Compose.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Supprime les deux conteneurs, le réseau et le volume créés à la main
docker rm -f db api
docker network rm padel-net
docker volume rm pgdata
```

---

## Exercice 4 : Tout décrire avec Docker Compose

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `compose.yaml` décrit, de façon **déclarative** et versionnée, tout ce que vous avez tapé à la main : services, volumes, variables, ordre de démarrage. Le réseau, Compose le crée tout seul.
* Un service peut partir d'une image **déjà construite** (`image:`, ici l'API du registre) ou être **construit sur place** (`build:`, ici le frontend).
* Compose pilote **un seul hôte** : ni répartition sur plusieurs machines, ni haute disponibilité.

</div>

### Étape 1 : Compléter `compose.yaml`

**À faire :** lisez le `compose.yaml` de départ, puis créez le fichier `.env`, jamais versionné, qui porte le mot de passe de la base.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le compose.yaml de départ : seul le service db est décrit
cat compose.yaml
# Copie le modèle du fichier d'environnement en .env (ignoré par Git)
cp .env.example .env
# Ouvre compose.yaml dans l'éditeur
micro compose.yaml
```

**À faire :** dans `micro`, placez le curseur sur la ligne vide **juste au-dessus** de `volumes:` (tout en bas), collez le bloc ci-dessous (`Ctrl+Maj+V`, ou clic droit → **Coller**), puis remplacez les **quatre** `???`. Enregistrez (`Ctrl+S`) et quittez (`Ctrl+Q`).

```yaml
  api:
    image: ${REGISTRE}/padel365/padel365/api:1.4.0   # l'image téléchargée à l'étape 0
    depends_on:
      db: { condition: ??? }
    environment:
      SPRING_DATASOURCE_URL: jdbc:postgresql://db:5432/padel365
      SPRING_DATASOURCE_USERNAME: postgres
      SPRING_DATASOURCE_PASSWORD: ${DB_PASSWORD}
    ports:
      - "???:8080"

  web:
    build: ???
    image: padel365/web:dev
    depends_on: [api]
    environment:
      API_URL: ???
    ports:
      - "8080:8080"

```

| `???` | Ce qu'il faut obtenir | Indice |
| :--- | :--- | :--- |
| `condition:` de `api` | l'API attend que `db` soit **en bonne santé** | `db` déclare un `healthcheck` ; la condition s'appelle `service_` suivi de « en bonne santé » en anglais |
| `ports:` de `api` | le port 8080 de l'API publié sur le port **8081** de `bootstrap` | même `-p` qu'à l'exercice 2 : `hôte:conteneur` |
| `build:` de `web` | le frontend construit depuis le dossier `web` | un chemin qui commence par `./` |
| `API_URL:` de `web` | l'adresse de l'API **vue depuis le conteneur `web`** | `http://<nom du service>:<port dans le conteneur>` |

<details class="tip" markdown>
<summary><strong>Réponse : les quatre valeurs</strong></summary>

`service_healthy`, `"8081:8080"`, `./web` et `http://api:8080`.

</details>

**À faire :** vérifiez le fichier sans rien lancer.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Affiche le fichier tel que Compose le comprend, ou l'erreur et sa ligne
docker compose config
```

Une erreur ? Le plus souvent, c'est l'indentation : `api:` et `web:` doivent commencer par **deux espaces**, comme `db:`.

### Étape 2 : Lancer l'application

**À faire :** lancez l'application complète, vérifiez l'état des services et interrogez l'API **à travers le frontend**.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Construit le frontend (une à deux minutes la première fois), puis lance db, api et web
docker compose up -d --build
# État des services (relancez tant que l'API est en « health: starting »)
docker compose ps
# L'API, à travers le frontend (port 8080)
curl -s localhost:8080/api/version
# Le réseau créé par Compose
docker network ls --filter name=padel365
# Le volume créé par Compose
docker volume ls --filter name=padel365
```

**À faire :** ouvrez Padel365 dans le navigateur de **votre poste**. Le port 8080 de `bootstrap` est déjà ouvert : il suffit de son adresse publique.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Adresse publique de bootstrap
curl -s https://checkip.amazonaws.com
```

Dans un nouvel onglet, ouvrez `http://<cette adresse>:8080` (par exemple `http://3.84.106.183:8080`) : le classement s'affiche.

![Padel365 servie par Compose : le frontend affiche le classement calculé par l'API à partir de la base](img/atelier04-padel365-compose.png)

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. La requête `/api/version` arrive sur le port 8080, celui du **frontend**. Qui la relaie jusqu'à l'API ?
2. Quel réseau Compose a-t-il créé ? Personne ne l'a déclaré : d'où vient-il ? Et pourquoi le volume s'appelle-t-il `padel365_pgdata`, et pas `pgdata` comme dans le fichier ?
3. Quelles valeurs de `compose.yaml` et de `.env` changeraient entre la recette et la production ?

</div>

### Étape 3 : Persistance, puis limite de Compose

**À faire :** vérifiez qu'un match survit à `docker compose down` puis `up`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Enregistre un match, cette fois à travers le frontend (port 8080)
curl -s -X POST localhost:8080/api/matchs -H 'Content-Type: application/json' -d '{"joueLe":"2026-01-10","lieu":"Atelier 04","joueurA1":1,"joueurA2":2,"joueurB1":3,"joueurB2":4,"score":"6-4 6-3"}'
# 13 matchs
curl -s localhost:8080/api/matchs | jq length
# Arrête et supprime les conteneurs (le volume, lui, reste)
docker compose down
# Relance l'application, puis attend 25 secondes
docker compose up -d
sleep 25
# Toujours 13 : le volume a gardé le match
curl -s localhost:8080/api/matchs | jq length
```

Rechargez la page dans le navigateur : votre match apparaît dans « Derniers matchs ».

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Relisez la ligne `ports:` du service `api` dans `compose.yaml`. Si l'on demandait deux copies de l'API (`docker compose up -d --scale api=2`), pourquoi la seconde ne pourrait-elle pas démarrer ?
2. Si `bootstrap` tombe, que devient Padel365 ? Qui relance les conteneurs sur une autre machine ?
3. Samedi, Padel365 passe à la télévision : dix fois plus de visiteurs. Qu'est-ce que Compose ne sait pas faire ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : question 1</strong></summary>

Sur une même machine, un port de l'hôte (le nombre **avant** les deux-points) ne peut être ouvert que par un seul conteneur à la fois.

</details>

**À faire :** arrêtez l'application et supprimez son volume.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Arrête tout et supprime aussi le volume (-v) : les matchs sont effacés
docker compose down -v
```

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

- [ ] `ping -c 1 db` échouait sur le réseau par défaut et réussissait sur `padel-net`.
- [ ] `curl -s localhost:8081/api/classement` renvoyait le classement, et `docker exec api id -u` affichait `10001`.
- [ ] Un match enregistré survivait à la recréation de `db` **avec** le volume `pgdata`, pas sans.
- [ ] `docker compose ps` montrait `db`, `api` et `web` en marche, et Padel365 s'affichait dans votre navigateur.
- [ ] Un match survivait à `docker compose down` puis `up`.
- [ ] Vous savez expliquer pourquoi deux copies de l'API ne peuvent pas publier le même port, et ce que Compose ne fait pas.

---

👉 Rendez-vous à l'[Atelier 05 : La CI construit et publie l'image](../05-CI-GitLab-Jenkins/1-GitLab-CI/README.md).
