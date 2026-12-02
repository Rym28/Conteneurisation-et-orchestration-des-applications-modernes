# Corrigé formateur — Atelier 02 : Conteneuriser Padel365 avec Docker

> Confidentiel : à diffuser uniquement en fin d'atelier. Chapitre 3 du programme MG7080, objectif 3. Durée : 45 min.

## Déroulé minuté

| Durée | Séquence |
| :--- | :--- |
| 5 min | Étape 0 : `ssh bootstrap`, clone, branche de départ |
| 15 min | Exercice 1 : contre-exemple lancé en arrière-plan, écriture de `.dockerignore` et du Dockerfile, construction, comparaison |
| 7 min | Exercice 2 : cache, API lancée seule |
| 15 min | Exercice 3 : `compose.yaml`, lancement, `/api/version`, persistance |
| 3 min | « À retenir », transition vers l'Atelier 03 |

Les constructions Maven sont le poste le plus long : c'est pourquoi le contre-exemple est construit **en arrière-plan** pendant l'écriture du Dockerfile. Mesuré sur un poste de test (non sur `bootstrap`) : 160 s pour `Dockerfile.simple`, 426 s pour le premier build multi-stage sans cache, et une reconstruction après modification du code qui ne rejoue que `COPY src` et `mvn package`. Les durées réelles sur `bootstrap` (`t3.large`) restent à mesurer lors de la répétition.

## Ce que le stagiaire doit trouver

Le stagiaire écrit lui-même ; aider en renvoyant à l'indice suivant, jamais à la solution.

Le `Dockerfile` et le `compose.yaml` complets sont ceux de la branche `main` de Padel365 ; l'énoncé n'en donne que le squelette.

## Préparation (avant la session)

Le dépôt Padel365 est un dépôt séparé (copie de travail du formateur : `c:\Traning\ib-cegos\padel365`), publié sur le GitLab de l'usine sous `padel365/padel365`.

### Contenu de `pratique-3.1-depart`

Les deux branches de départ prévues à l'origine (`pratique-3.1-depart` pour le Dockerfile, `pratique-3.2-depart` pour Compose) sont **fusionnées** en une seule branche, `pratique-3.1-depart`, pour tenir en 45 min. Créée à partir de `main` :

1. supprimer `api/Dockerfile` et `api/.dockerignore` ;
2. dans `compose.yaml`, supprimer les services `api` et `web` (ne garder que `db` et la clé `volumes:`).

`api/Dockerfile.simple`, `web/Dockerfile`, `web/.dockerignore` et `.env.example` restent en place.

```bash
git switch -c pratique-3.1-depart main
git rm -q api/Dockerfile api/.dockerignore
# éditer compose.yaml : ne garder que le service db et volumes:
git commit -am "chore: préparer la pratique 3.1"
git push -u origin pratique-3.1-depart
```

## Fichiers attendus en fin d'atelier

`api/.dockerignore`, `api/Dockerfile` et `compose.yaml` identiques à ceux de `main` (le Dockerfile complet figure dans l'indice replié de l'énoncé).

## Réponses attendues

**Exercice 1, étape 3**
1. Environ 1,13 Go contre 415 Mo (rapport de 2,7, mesuré). L'image `simple` embarque le JDK complet, Maven, le dépôt local Maven (`~/.m2`), les sources et le dossier `target/`.
2. `simple` : root (`uid=0`) ; `dev` : `uid=10001(app)`. Si l'application est compromise, l'attaquant hérite des droits du processus : root dans le conteneur facilite l'évasion vers l'hôte et la modification de l'image en cours d'exécution. Kubernetes peut en outre refuser un conteneur root (`runAsNonRoot`, Atelier 03).
3. Moins de stockage dans le registre, moins de transfert réseau à chaque déploiement (×10 serveurs, ×chaque version), démarrage plus rapide des nouveaux nœuds, moins de transfert facturé ; et moins de logiciels donc moins de vulnérabilités à corriger (Atelier 07, Trivy).
4. `target/` : artefacts de build locaux, inutiles et volumineux (et sources de builds non reproductibles) ; `.env` : secrets, qui finiraient dans le contexte et potentiellement dans l'image.

**Exercice 2, étape 1**
1. `WORKDIR /src`, `COPY pom.xml .`, `RUN mvn … dependency:go-offline` (et côté exécution `WORKDIR /app`, `RUN addgroup…`) sont `CACHED` (vérifié). `COPY src ./src` est rejouée parce que le contenu de `src` a changé : le cache est invalidé à partir de la première couche dont l'entrée change, et toutes les suivantes sont rejouées.
2. `COPY . .` changerait à chaque modification : le téléchargement des dépendances (fait dans le même `RUN mvn package`) serait rejoué à chaque fois.
3. Une modification du `pom.xml` (ou un `--no-cache`, ou un changement de l'image de base).

**Exercice 3, étape 2**
1. Compose crée un réseau dédié au projet ; son DNS interne résout le **nom du service** (`db`) en adresse du conteneur.
2. Le Nginx du conteneur `web` : `location /api/` relaie vers `${API_URL}` = `http://api:8080` (fichier `web/nginx/default.conf.template`).
3. Oui : `GIT_COMMIT=$(git rev-parse --short HEAD)` est transmis à l'API, qui l'expose. Sur le cluster, il permettra de vérifier quelle version a réellement été déployée (Ateliers 04 et 06).

**Exercice 3, étape 3**
1. PostgreSQL écrit dans `/var/lib/postgresql/data`, monté sur le volume nommé `pgdata` : le volume vit indépendamment des conteneurs, `down` ne le supprime pas.
2. `-v` supprime les volumes nommés du projet. Utile pour repartir de zéro en développement ou en test ; jamais sur un environnement dont les données comptent.
3. Elles seraient perdues : la couche d'écriture est supprimée avec le conteneur, et une mise à jour d'image impose de recréer le conteneur.

## Points de vigilance

* **Le `wait` de l'étape 3 de l'exercice 1** n'attend que les tâches lancées dans **le même** terminal. Si le stagiaire a rouvert `ssh bootstrap` entre-temps, `wait` rend la main tout de suite : `tail -n 2 /tmp/simple.log` montre si la construction est finie (`naming to docker.io/padel365/api:simple`), sinon attendre et relancer `docker images`.
* **Deux constructions Maven en parallèle** sur `t3.large` : c'est voulu (gain de temps), mais elles se partagent les 2 vCPU. Si le réseau de la salle est lent, construire le contre-exemple seulement si le temps le permet : la comparaison de taille peut se faire avec les chiffres de l'énoncé.
* **Erreur `DB_PASSWORD` non défini** au `docker compose up` : `.env` n'a pas été créé (`cp .env.example .env`).
* **L'API reste `health: starting`** pendant 20 à 40 s (démarrage Spring + Flyway) : relancer `docker compose ps`.
* **Port 8080 déjà pris** sur `bootstrap` (tunnel de l'Atelier 00, autre application) : `docker compose ps` montre le service `web` en erreur ; libérer le port ou changer la publication en `"8088:8080"`.
* **Comptage des matchs** : `jq length` compte les éléments du tableau JSON renvoyé par `/api/matchs`. Ne pas utiliser `grep -c '"id"'`, qui compterait aussi les identifiants des joueurs.
