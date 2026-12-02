# Exercice : Création d'un fichier Docker Compose pour une application de vote

## Objectif
Dans cet exercice, vous allez créer un fichier `docker-compose.yml` pour orchestrer plusieurs services d'une application de vote. Cette application comprend plusieurs composants, y compris des services pour le vote, l'affichage des résultats, des bases de données et des files d'attente.

## Description des services

L’application *Voting App* est composée de plusieurs micro-services, ceux utilisés pour la version 2 sont les suivants:

![img_1.png](images/img_1.png)

* vote-ui: front-end permettant à un utilisateur de voter entre 2 options
* vote: back-end réceptionnant les votes
* result-ui: front-end permettant de visualiser les résultats
* result: back-end mettant à disposition les résultats
* redis: database redis dans laquelle sont stockés les votes
* worker: service qui récupère les votes depuis redis et consolide les résultats dans une database postgres
* db: database postgres dans laquelle sont stockés les résultats
## Étapes à suivre

### 1. Créez un fichier `compose.yaml` et ajoutez la configuration des services

Créez un fichier nommé `compose.yaml` à la racine de votre projet.

- **vote**: Ce service utilise l'image `voting/vote:v1.0.13` et dépend de `redis`. Il est connecté aux réseaux `front-tier` et `back-tier`.
- **vote-ui**: Ce service utilise l'image `voting/vote-ui:v1.0.19` et dépend de `vote`. Il expose le port 5000 et est connecté au réseau `front-tier`.
- **result**: Ce service utilise l'image `voting/result:v1.0.16` et dépend de `db`. Il est connecté aux réseaux `front-tier` et `back-tier`.
- **result-ui**: Ce service utilise l'image `voting/result-ui:v1.0.15`, dépend de `result`, expose le port 5001. Il est connecté au réseau `front-tier`.
- **worker**: Ce service utilise l'image `voting/worker:v1.0.15` et dépend de `redis` et `db`. Il est connecté au réseau `back-tier`.
- **redis**: Ce service utilise l'image `redis:7.0.5-alpine3.16`, expose le port 6379, et est connecté au réseau `back-tier`.
- **db**: Ce service utilise l'image `postgres:15.0-alpine3.16`, définit des variables d'environnement pour l'utilisateur et le mot de passe PostgreSQL (POSTGRES_USER: "postgres" et POSTGRES_PASSWORD: "postgres), expose le port 5432, définit le volume "db-data:/var/lib/postgresql/data") et est connecté au réseau `back-tier`.

### 2. Déployer l'application

### 3. Vérifier le déploiement

### 4. Arrêter et supprimer tous les conteneurs avec docker compose
