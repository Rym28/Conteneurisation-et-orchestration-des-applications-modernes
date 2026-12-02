# Padel365

Padel365 permet à un club de padel d'enregistrer ses joueurs et ses matchs, et d'afficher le classement.
C'est l'application **fil rouge de la formation DevOps** : ce dépôt contient l'application
et tout ce que les pratiques construisent autour (conteneurs, Kubernetes, CI/CD, IaC, GitOps,
sécurité, observabilité).

```
Navigateur ──► web (React + Nginx) ──/api──► api (Spring Boot 4, Java 21) ──► PostgreSQL 17
```

## Démarrage rapide

Prérequis : Docker et Docker Compose.

```bash
cp .env.example .env          # mot de passe de la base (jamais versionné)
docker compose up -d --build
```

- Application : http://localhost:8080
- API directe : http://localhost:8081/api/version
- Métriques : http://localhost:8081/actuator/prometheus

Au premier démarrage, Flyway crée le schéma et charge un jeu de démonstration
(8 joueurs fictifs, 12 matchs).

## Développer sans conteneur

```bash
# base de données seule
docker compose up -d db

# API (Java 21, Maven)
cd api && mvn spring-boot:run          # http://localhost:8080

# frontend (Node 22) : /api est relayé vers localhost:8080
cd web && npm install && npm run dev   # http://localhost:5173
```

Tests : `cd api && mvn verify` (tests unitaires + rapport de couverture JaCoCo dans `target/site/jacoco`).

## L'API

| Méthode | Chemin | Rôle |
|---|---|---|
| GET | `/api/version` | Version et commit déployés |
| GET | `/api/classement` | Classement : 3 pts par victoire, 1 pt par défaite |
| GET, POST | `/api/joueurs` | Lister, créer un joueur |
| GET, POST | `/api/matchs` | Lister, enregistrer un match (le vainqueur est déduit du score) |
| GET | `/actuator/health`, `/actuator/prometheus` | Santé (sondes Kubernetes) et métriques |

Exemple :

```bash
curl -X POST localhost:8081/api/matchs -H 'Content-Type: application/json' -d '{
  "joueLe": "2026-11-28", "lieu": "Smash Arena",
  "joueurA1": 1, "joueurA2": 2, "joueurB1": 3, "joueurB2": 4,
  "score": "6-4 3-6 7-5"
}'
```

Règles du score : 2 sets gagnants ; un set se gagne 6-x (x ≤ 4), 7-5 ou 7-6.
Les erreurs sont renvoyées au format `application/problem+json` (400 validation, 404, 422 règle métier).

## Arborescence

| Dossier | Contenu | Chapitre |
|---|---|---|
| `api/` | API Spring Boot, `Dockerfile` multi-stage, `Dockerfile.simple` (contre-exemple) | 3 |
| `web/` | Frontend React (Vite), Nginx non root | 3 |
| `compose.yaml` | Environnement local complet | 3 |
| `k8s/` | Manifestes Kubernetes « à la main » | 4 |
| `charts/padel365/` | Chart Helm : valeurs dev et prod, ServiceMonitor, PrometheusRule, OpenTelemetry | 4, 9 |
| `Jenkinsfile` | Build, tests, SonarQube, Trivy, publication, SBOM, signature, déploiement GitOps | 5, 7, 8 |
| `infra/` | OpenTofu : réseau + machines de recette, tags de coûts, état chiffré | 6 |
| `ansible/` | Playbook de socle (comptes, SSH durci, Docker) | 6 |
| `argocd/` | Applications Argo CD dev (automatique) et prod (manuelle) | 7 |
| `monitoring/` | Tableau de bord Grafana RED à importer | 9 |
| `charge/` | Scripts k6 : charge normale et pannes simulées | 9 |

## Correspondance avec les pratiques

| Pratique | Fichiers |
|---|---|
| 2.1 – 2.2 | `api/src/main/java/fr/padel365/version/VersionController.java` |
| 3.1 | `api/Dockerfile`, `api/.dockerignore`, `api/Dockerfile.simple` |
| 3.2 | `compose.yaml`, `.env.example` |
| 4.1 | `k8s/` |
| 4.2 | `charts/padel365/` |
| 5.1 – 5.2 | `Jenkinsfile` (étapes Build, Tests, Images, Publier) |
| 6.1 – 6.2 | `infra/`, `ansible/` |
| 7.1 – 7.2 | `argocd/`, étape « Déployer (GitOps) » du `Jenkinsfile` |
| 8.1 – 8.3 | `Jenkinsfile` (Qualité, Quality Gate, Scan, SBOM et signature), `.trivyignore` |
| 9.1 – 9.3 | `charts/padel365/templates/monitoring.yaml`, valeurs `api.otel`, `monitoring/`, `charge/` |

## Préparer les branches de départ des pratiques

La branche `main` est le **corrigé final**. Chaque pratique part d'une branche `pratique-N.x-depart`
où l'élément à construire est retiré ou réduit à un squelette :

| Branche | À retirer ou simplifier |
|---|---|
| `pratique-2.1-depart` | méthode `version()` de `VersionController.java` remplacée par un commentaire `TODO`, `VersionControllerTest.java` supprimé |
| `pratique-3.1-depart` | `api/Dockerfile` et `api/.dockerignore` supprimés |
| `pratique-3.2-depart` | `compose.yaml` réduit au seul service `db` |
| `pratique-4.2-depart` | templates `api-deployment.yaml` et `web-deployment.yaml` vidés |
| `pratique-5.1-depart` | `Jenkinsfile` supprimé |
| `pratique-5.2-depart` | `Jenkinsfile` limité aux étapes Build et Tests |
| `pratique-6.1-depart` | `data "aws_ami"` et `aws_instance` retirés de `infra/main.tf`, `infra/outputs.tf` vidé |
| `pratique-7.2-depart` | étape « Déployer (GitOps) » retirée du `Jenkinsfile` |
| `pratique-8.1-depart` | étapes Qualité, Quality Gate, Scan, SBOM et signature retirées |
| `pratique-8.2-depart` | ajouter au `pom.xml` une dépendance volontairement obsolète, par exemple `org.apache.commons:commons-text:1.9` (CVE-2022-42889) |
| `pratique-9.1-depart` | `micrometer-registry-prometheus` retiré du `pom.xml`, ServiceMonitor désactivé |

## Démonstrations d'observabilité

Deux réglages, désactivés par défaut, servent aux pratiques du chapitre 9 :

| Réglage (Helm) | Variable (Compose) | Effet |
|---|---|---|
| `api.demo.latenceClassementMs` | `DEMO_LATENCE_MS` | ajoute une latence à `/api/classement` (trace lente à retrouver dans Tempo) |
| `api.demo.tauxErreurs` | `DEMO_TAUX_ERREURS` | renvoie une part de réponses 503 (déclenche l'alerte) |

## Environnement de formation attendu

- Cluster Kubernetes (k3d) avec un contrôleur Ingress, `kube-prometheus-stack` (label `release: kube-prometheus-stack`),
  Grafana Tempo et un OpenTelemetry Collector joignable sur `otel-collector:4318`
- GitLab CE et son registre (`registry.local`), dépôts `padel365/app` et `padel365/gitops`
- Jenkins avec un agent `docker` (Maven, Docker, Trivy, Cosign, yq) et les credentials
  `registry`, `gitops`, `cosign-key`, `cosign-pass` ; serveur SonarQube déclaré sous le nom `sonar`
- Argo CD installé dans le namespace `argocd`

## Avant la première utilisation

- Générer et versionner `web/package-lock.json` (`npm install`), puis passer le Dockerfile sur `npm ci` seul
- Vérifier les versions (Spring Boot, images de base, agent OpenTelemetry, AMI Ubuntu dans `infra/recette.tfvars`)
- Remplacer les adresses `gitlab.local` et `registry.local` par celles de votre plateforme
