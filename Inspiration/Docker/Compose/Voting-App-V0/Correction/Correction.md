# Correction : Création d'un fichier Docker Compose pour une application de vote

### 1. Créez un fichier `compose.yaml`

Créez un fichier nommé `compose.yaml` à la racine de votre projet avec ce contenu:

```
services:
  vote:
    image: voting/vote:v1.0.13
    depends_on:
      - redis
    networks:
      - front-tier
      - back-tier

  vote-ui:
    image: voting/vote-ui:v1.0.19
    depends_on:
      - vote
    ports:
      - "5000:80"
    networks:
      - front-tier

  result:
    image: voting/result:v1.0.16
    depends_on:
      - db
    networks:
      - front-tier
      - back-tier

  result-ui:
    image: voting/result-ui:v1.0.15
    depends_on:
      result:
        condition: service_started
    ports:
      - "5001:80"
    networks:
      - front-tier
  worker:
    image: voting/worker:v1.0.15
    depends_on:
      - redis
      - db
    networks:
      - back-tier

  redis:
    image: redis:7.0.5-alpine3.16
    ports:
      - 6379:6379
    networks:
      - back-tier

  db:
    image: postgres:15.0-alpine3.16
    environment:
      POSTGRES_USER: "postgres"
      POSTGRES_PASSWORD: "postgres"
    volumes:
      - "db-data:/var/lib/postgresql/data"
    ports:
      - 5432:5432
    networks:
      - back-tier

volumes:
  db-data:

networks:
  front-tier:
  back-tier:

```

### 2. Déploiement de l'application

Déployer l'application. exécutez la commande suivante dans le terminal à la racine de votre projet:

```sh
docker-compose up -d
```

Cette commande va démarrer tous les services définis dans le fichier `compose.yaml` en arrière-plan.

### 3. Vérification du déploiement

Pour vérifier que tous les services fonctionnent correctement, utilisez la commande suivante:

```sh
docker-compose ps
```
Cette commande liste tous les services en cours d'exécution et leur état.

### 4. Suppression

```sh
docker compose down -v
```
