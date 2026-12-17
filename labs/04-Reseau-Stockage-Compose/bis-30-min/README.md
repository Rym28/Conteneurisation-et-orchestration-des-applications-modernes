# Atelier 04bis : Réseau, stockage et Docker Compose (version 30 min)

### Objectifs Pédagogiques :
* **Constater** que, sur un réseau personnalisé, les conteneurs se joignent **par leur nom**.
* **Relier** l'API Padel365 à sa base et **publier** un seul port vers l'extérieur.
* **Prouver** que les données survivent au conteneur grâce à un **volume**.
* **Lancer** l'application complète en une commande avec `compose.yaml`.

**Durée : 30 minutes** · Étape 0 (3 min) · Exercice 1 (4 min) · Exercice 2 (6 min) · Exercice 3 (6 min) · Exercice 4 (11 min)

Mêmes objectifs que l'[Atelier 04](../README.md), en plus court : faites l'un **ou** l'autre, selon la consigne du formateur.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../../00-Installation-Cluster-CloudShell/README.md). Docker et `jq` sont installés sur `bootstrap`.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab.
* Cet atelier ne dépend pas de l'Atelier 03 : il part de l'image de l'API publiée par le formateur.
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer.

</div>

```text
compose.yaml ── web (port 8080) ──/api──► api (port 8081) ──► db (PostgreSQL)
                                                               └─ volume pgdata
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* **Une étape = un bloc** : copiez tout le bloc dans le terminal (`Ctrl+Maj+V` pour coller), puis lisez le résultat attendu juste en dessous.
* Une seule question par exercice ; la réponse est repliée juste après.
* Si une étape tourne mal, relancez `atelier 04` : vous repartez de zéro.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap` (3 min)

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare l'atelier (branche de départ, ménage d'un essai précédent)
atelier 04
# Se connecte au registre (identifiant GitLab, puis jeton) ; « Login Succeeded » attendu
docker login $REGISTRE
# Télécharge l'image de l'API publiée par le formateur
docker pull $REGISTRE/padel365/padel365/api:1.4.0
```

---

## Exercice 1 : Se joindre par son nom (4 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Sur le réseau **par défaut**, un conteneur ne trouve pas les autres par leur nom.
* Sur un réseau **personnalisé**, Docker fournit un annuaire (DNS) : chaque conteneur est joignable **par son nom**.

</div>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# 1. Une base sur le réseau par défaut, puis un « ping » vers elle, par son nom
docker run -d --name db -e POSTGRES_PASSWORD=atelier postgres:17-alpine
docker run --rm alpine:3.21 ping -c 1 db
docker rm -f db
# 2. Un réseau personnalisé, la même base dessus, le même ping
docker network create padel-net
docker run -d --name db --network padel-net -e POSTGRES_DB=padel365 -e POSTGRES_PASSWORD=atelier postgres:17-alpine
docker run --rm --network padel-net alpine:3.21 ping -c 1 db
```

**Résultat attendu :** le premier ping affiche `bad address 'db'` ; le second, `1 packets received`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi viser la base **par son nom** plutôt que par son adresse IP ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

L'adresse IP d'un conteneur change chaque fois qu'il est recréé ; son nom, lui, reste le même. Sur `padel-net`, Docker traduit le nom en adresse.

</details>

---

## Exercice 2 : Relier l'API à sa base (6 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* L'adresse de la base n'est pas écrite dans l'image : on la donne au lancement (`-e`). La même image sert avec n'importe quelle base.
* Publier un port (`-p`) ouvre **une seule porte** depuis `bootstrap` ; la base reste privée.

</div>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Lance l'API sur padel-net ; elle trouve la base par son nom, db ; son port 8080 est publié sur le 8081 de bootstrap
docker run -d --name api --network padel-net -p 8081:8080 \
  -e SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/padel365 \
  -e SPRING_DATASOURCE_PASSWORD=atelier \
  $REGISTRE/padel365/padel365/api:1.4.0
# Attend 30 secondes, le temps que l'API démarre
sleep 30
# Le classement, calculé par l'API à partir de la base
curl -s localhost:8081/api/classement
# Les conteneurs en marche : regardez la colonne PORTS
docker ps
```

**Résultat attendu :** le classement s'affiche (une liste de joueurs). Dans `docker ps`, l'API a `0.0.0.0:8081->8080/tcp` (publié) ; la base a seulement `5432/tcp`, sans flèche (pas publié).

<details class="tip" markdown>
<summary><strong>Indice : <code>curl</code> n'affiche rien</strong></summary>

L'API n'a pas fini de démarrer : attendez 10 secondes et relancez le `curl`. Pour voir où elle en est : `docker logs api | tail -5`.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. La base n'est pas publiée sur `bootstrap`, et pourtant l'API la joint. Est-ce un défaut ou une qualité ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Une qualité : la base n'est joignable que par les conteneurs de `padel-net`, pas depuis l'extérieur. On ne publie que ce que les utilisateurs doivent atteindre.

</details>

---

## Exercice 3 : Où vivent les données ? (6 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Ce qu'un conteneur écrit disparaît **avec lui**.
* Un **volume** est un espace de stockage géré par Docker, qui **survit** au conteneur.

</div>

On travaille sur une base d'essai, `essai`, pour ne pas toucher à celle de l'API. On y écrit une ligne, on supprime le conteneur, on le recrée, puis on relit.

### Étape 1 : Sans volume

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Ménage d'un essai précédent (rien n'est affiché s'il n'y en a pas)
docker rm -f essai 2>/dev/null; docker volume rm notes 2>/dev/null
# Une base d'essai, sans volume ; attend qu'elle soit prête
docker run -d --name essai -e POSTGRES_PASSWORD=atelier postgres:17-alpine
until docker exec essai pg_isready -h 127.0.0.1 -q; do sleep 1; done
# Écrit une ligne dans une table « note »
docker exec essai psql -U postgres -c "CREATE TABLE note(texte text); INSERT INTO note VALUES ('bonjour');"
# Supprime le conteneur, le recrée à l'identique, attend qu'il soit prêt
docker rm -f essai
docker run -d --name essai -e POSTGRES_PASSWORD=atelier postgres:17-alpine
until docker exec essai pg_isready -h 127.0.0.1 -q; do sleep 1; done
# Relit la table
docker exec essai psql -U postgres -c "SELECT * FROM note;"
```

**Résultat attendu :** `relation "note" does not exist` : la ligne a disparu avec le conteneur.

### Étape 2 : Avec un volume

La seule différence : l'option `-v notes:/var/lib/postgresql/data` range les fichiers de la base dans le volume `notes`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Même essai, avec le volume « notes »
docker rm -f essai
docker run -d --name essai -v notes:/var/lib/postgresql/data -e POSTGRES_PASSWORD=atelier postgres:17-alpine
until docker exec essai pg_isready -h 127.0.0.1 -q; do sleep 1; done
docker exec essai psql -U postgres -c "CREATE TABLE note(texte text); INSERT INTO note VALUES ('bonjour');"
docker rm -f essai
docker run -d --name essai -v notes:/var/lib/postgresql/data -e POSTGRES_PASSWORD=atelier postgres:17-alpine
until docker exec essai pg_isready -h 127.0.0.1 -q; do sleep 1; done
docker exec essai psql -U postgres -c "SELECT * FROM note;"
```

**Résultat attendu :** la ligne `bonjour` est toujours là : le volume a survécu au conteneur.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Avec ou sans volume, le conteneur a été supprimé. Pourquoi la ligne n'a-t-elle survécu qu'avec le volume ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Sans volume, les fichiers de la base sont dans le conteneur et disparaissent avec lui. Avec le volume, ils sont rangés à part, sur le disque de `bootstrap` : le nouveau conteneur les retrouve.

</details>

**À faire :** faites le ménage avant Compose.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Supprime les conteneurs, le réseau et le volume créés à la main
docker rm -f essai db api
docker network rm padel-net
docker volume rm notes
```

---

## Exercice 4 : Tout décrire avec Docker Compose (11 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `compose.yaml` décrit dans un fichier tout ce que vous avez tapé à la main : conteneurs, variables, ports, volume. Le réseau, Compose le crée tout seul.
* Une commande lance tout : `docker compose up`. Mais Compose pilote **une seule machine**.

</div>

### Étape 1 : Écrire `compose.yaml`

**À faire :** copiez tout le bloc : il crée `compose.yaml` et le fichier `.env` qui porte le mot de passe (jamais versionné). Puis remplacez les **deux** `???` dans `micro`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le mot de passe de la base, dans .env (ignoré par Git)
cp .env.example .env
# Crée compose.yaml (tout le bloc, jusqu'à la ligne FIN comprise)
cat > compose.yaml <<'FIN'
services:
  db:                                      # la base, comme à l'exercice 1
    image: postgres:17-alpine
    environment:
      POSTGRES_DB: padel365
      POSTGRES_PASSWORD: ${DB_PASSWORD}    # lu dans .env
    volumes:
      - pgdata:/var/lib/postgresql/data    # le volume, comme à l'exercice 3
    healthcheck:                           # « prête ? », pour que l'API l'attende
      test: ["CMD-SHELL", "pg_isready -U postgres -d padel365"]
      interval: 5s
      retries: 10

  api:                                     # l'API, comme à l'exercice 2
    image: ${REGISTRE}/padel365/padel365/api:1.4.0
    depends_on:
      db: { condition: service_healthy }   # démarre quand db est prête
    environment:
      SPRING_DATASOURCE_URL: jdbc:postgresql://db:5432/padel365
      SPRING_DATASOURCE_USERNAME: postgres
      SPRING_DATASOURCE_PASSWORD: ${DB_PASSWORD}
    ports:
      - "???:8080"                         # ① le port de bootstrap, comme -p à l'exercice 2

  web:                                     # le frontend, construit depuis le dossier web
    build: ./web
    image: padel365/web:dev
    depends_on: [api]
    environment:
      API_URL: ???                         # ② l'adresse de l'API vue depuis web : http://<service>:<port>
    ports:
      - "8080:8080"

volumes:
  pgdata:
FIN
# Ouvre le fichier pour remplacer les deux ??? (Ctrl+S pour enregistrer, Ctrl+Q pour quitter)
micro compose.yaml
```

| `???` | Ce qu'il faut écrire |
| :---: | :--- |
| ① | le port de `bootstrap` où publier l'API : le même qu'à l'exercice 2, **8081** |
| ② | l'adresse de l'API **vue depuis le conteneur `web`** : le nom du service, `api`, et le port **dans** le conteneur, `8080` |

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

① `"8081:8080"` ; ② `http://api:8080`. Sans éditeur, cette commande remplace les deux `???` :

```bash
# Remplace le 1er ??? par 8081, le 2e par l'adresse de l'API
sed -i 's/"???:8080"/"8081:8080"/; s|API_URL: ???|API_URL: http://api:8080|' compose.yaml
```

</details>

### Étape 2 : Lancer l'application

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Vérifie le fichier : aucune ligne affichée = plus de ??? ; puis Compose relit le fichier (erreur = ligne en cause)
grep -n "???" compose.yaml
docker compose config -q
# Construit le frontend (une à deux minutes la première fois), puis lance db, api et web
docker compose up -d --build
# Attend 30 secondes que l'API démarre, puis affiche l'état des trois services
sleep 30
docker compose ps
# L'API, à travers le frontend (port 8080)
curl -s localhost:8080/api/version
# Adresse publique de bootstrap, pour votre navigateur
curl -s https://checkip.amazonaws.com
```

**Résultat attendu :** trois services `Up` (`db` et `api` en `healthy`), puis la version de l'API. Dans un nouvel onglet de votre navigateur, ouvrez `http://<adresse affichée>:8080` : le classement s'affiche.

![Padel365 servie par Compose : le frontend affiche le classement calculé par l'API à partir de la base](img/atelier04-padel365-compose.png)

<details class="tip" markdown>
<summary><strong>Indice : une erreur au lancement</strong></summary>

* **`docker compose config` signale une ligne** : un `???` reste, ou une indentation a bougé. Relancez le bloc de l'étape 1 (il réécrit le fichier), puis utilisez la commande `sed` de la réponse.
* **`api` reste en `starting`** : attendez 20 secondes, puis `docker compose ps` de nouveau.
* **La page ne s'ouvre pas** : vérifiez l'adresse (`http://`, pas `https://`) et le port `8080`.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Si `bootstrap` tombe en panne, que devient Padel365 ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Elle s'arrête : Compose pilote **une seule machine**, et personne ne relance les conteneurs ailleurs. C'est ce que fera Kubernetes, à l'Atelier 06.

</details>

**À faire :** arrêtez l'application et supprimez son volume.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Arrête tout et supprime aussi le volume (-v)
docker compose down -v
```

---

## À retenir

* Sur un **réseau personnalisé**, les conteneurs se joignent **par leur nom** ; jamais d'adresse IP de conteneur dans une configuration.
* Publier un port (`-p`) ouvre une seule porte : la base reste privée.
* Les données durables vont dans un **volume** : il survit au conteneur.
* `compose.yaml` décrit tout l'environnement dans un fichier versionné ; les secrets restent dans `.env`, jamais dans Git.
* Compose pilote **une seule machine** : pas de reprise sur une autre, pas de mise à l'échelle réelle.

---

## Critères de Validation (Checklist)

- [ ] Le `ping` par le nom échouait sur le réseau par défaut et réussissait sur `padel-net`.
- [ ] `curl -s localhost:8081/api/classement` renvoyait le classement.
- [ ] La ligne `bonjour` disparaissait sans volume et survivait avec le volume.
- [ ] Padel365, lancée par `docker compose up`, s'affichait dans votre navigateur.

---

👉 Rendez-vous à l'[Atelier 05 : La CI construit et publie l'image](../../05-CI-GitLab-Jenkins/1-GitLab-CI/README.md).
