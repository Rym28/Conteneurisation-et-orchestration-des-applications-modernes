### Commandes de base pour Docker Swarm

#### Initialisation du Swarm
Pour démarrer Docker Swarm sur votre machine :
```bash
docker swarm init
```

#### Rejoindre un Swarm en tant que worker
Si vous avez un Swarm actif et que vous voulez ajouter un nœud comme worker :
```bash
docker swarm join --token <token> <IP:port>
```

#### Rejoindre un Swarm en tant que manager
Pour rejoindre un Swarm en tant que manager (nécessite un token manager) :
```bash
docker swarm join-token manager
```

#### Voir les nœuds dans le Swarm
Pour lister tous les nœuds dans votre Swarm :
```bash
docker node ls
```

#### Créer un service
Pour déployer un service dans le Swarm :
```bash
docker service create --name <service_name> <image>
```

#### Voir les services en cours d'exécution
Pour lister tous les services en cours d'exécution dans le Swarm :
```bash
docker service ls
```

#### Mettre à jour un service
Pour mettre à jour un service dans le Swarm avec une nouvelle image ou d'autres configurations :
```bash
docker service update --image <new_image> <service_name>
```

#### Supprimer un service
Pour supprimer un service du Swarm :
```bash
docker service rm <service_name>
```

#### Voir les tâches d'un service
Pour voir les tâches (instances) d'un service dans le Swarm :
```bash
docker service ps <service_name>
```

#### Échelle d'un service
Pour augmenter ou diminuer le nombre d'instances d'un service dans le Swarm :
```bash
docker service scale <service_name>=<num_instances>
```

### Gestion du Swarm

#### Promouvoir un nœud au rang de manager
Pour promouvoir un nœud au rang de manager dans le Swarm :
```bash
docker node promote <node_id>
```

#### Révoquer le statut de manager d'un nœud
Pour retirer le statut de manager d'un nœud dans le Swarm :
```bash
docker node demote <node_id>
```


### Commandes de base pour Docker Stack

#### Déployer une stack
Pour déployer une stack de services dans Docker Swarm à partir d'un fichier `docker-compose.yml` :
```bash
docker stack deploy -c <docker-compose-file> <stack_name>
```

#### Mettre à jour une stack
Pour mettre à jour une stack existante avec de nouveaux paramètres ou une nouvelle version :
```bash
docker stack deploy -c <docker-compose-file> <stack_name>
```

#### Supprimer une stack
Pour supprimer une stack et tous ses services associés du Swarm :
```bash
docker stack rm <stack_name>
```

#### Voir les services d'une stack
Pour lister tous les services d'une stack spécifique dans le Swarm :
```bash
docker stack services <stack_name>
```

#### Voir les tâches d'un service dans une stack
Pour voir les tâches (instances) d'un service spécifique appartenant à une stack dans le Swarm :
```bash
docker stack ps <stack_name>_<service_name>
```

#### Échelle d'un service dans une stack
Pour augmenter ou diminuer le nombre d'instances d'un service spécifique dans une stack du Swarm :
```bash
docker service scale <stack_name>_<service_name>=<num_instances>
```

#### Voir les logs d'un service dans une stack
Pour afficher les logs d'un service spécifique dans une stack du Swarm :
```bash
docker service logs <stack_name>_<service_name>
```
