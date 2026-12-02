### Exercice: Migration de Docker Compose vers Docker Swarm

#### Objectif

L'objectif de cet exercice est de vous familiariser avec la migration d'un fichier Docker Compose pour l'utilisation avec Docker Swarm. Vous allez prendre un fichier Docker Compose existant (celui de Voting-APP-V0), l'adapter pour Docker Swarm, et ensuite le déployer en tant que stack Swarm.

#### Étapes de l'Exercice

1. **Préparation de l'Environnement**:
    - Assurez-vous que Docker est installé sur votre machine.
    - Initialisez Docker Swarm si ce n'est pas déjà fait.

2. **Fichier Docker Compose Initial**:
    - Voici le fichier Docker Compose de départ:

```yaml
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
      - result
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

3. **Migration vers Docker Swarm**:
    - Adaptez le fichier Docker Compose pour qu'il soit compatible avec Docker Swarm.
    - Assurez-vous d'ajouter les sections `deploy` et les vérifications de santé (healthchecks) nécessaires.

4. **Déploiement de la Stack Swarm**:
    - Utilisez la commande `docker stack deploy` pour déployer votre stack sur Docker Swarm.

#### Correction de l'Exercice

Voici le fichier adapté pour Docker Swarm (la correction):

```yaml
services:
  vote:
    image: voting/vote:v1.0.13
    networks:
      - front-tier
      - back-tier
    deploy:
      replicas: 3
      restart_policy:
        condition: on-failure

  vote-ui:
    image: voting/vote-ui:v1.0.19
    ports:
      - "5000:80"
    networks:
      - front-tier
    depends_on:
      - vote
    deploy:
      replicas: 3
      restart_policy:
        condition: on-failure

  result:
    image: voting/result:v1.0.16
    networks:
      - front-tier
      - back-tier
    deploy:
      replicas: 3
      restart_policy:
        condition: on-failure

  result-ui:
    image: voting/result-ui:v1.0.15
    ports:
      - "5001:80"
    networks:
      - front-tier
    deploy:
      replicas: 3
      restart_policy:
        condition: on-failure

  worker:
    image: voting/worker:v1.0.15
    networks:
      - back-tier
    deploy:
      replicas: 2
      restart_policy:
        condition: on-failure

  redis:
    image: redis:7.0.5-alpine3.16
    ports:
      - 6379:6379
    networks:
      - back-tier
    deploy:
      replicas: 2
      restart_policy:
        condition: on-failure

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
    deploy:
      replicas: 2
      restart_policy:
        condition: on-failure
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 30s
      timeout: 10s
      retries: 5

volumes:
  db-data:

networks:
  front-tier:
  back-tier:
```

### Instructions de Déploiement

1. **Initialisez Docker Swarm** (si ce n'est pas déjà fait):
   ```sh
   docker swarm init
   ```

2. **Déployez la stack Docker Swarm**:
   ```sh
   docker stack deploy -c docker-compose.yml my_stack
   ```

3. **Vérifiez les Services Déployés**:
   ```sh
   docker stack services my_stack
   ```
   
On peut vérifier que la page de vote fonctionne correctement en raison de la définition de plusieurs réplicas. 

![img.png](images/img.png)

En rafraîchissant la page (F5), on peut observer que différents conteneurs du même service de vote sont en activité, ce qui confirme son bon fonctionnement.

![img_1.png](images/img_1.png)

