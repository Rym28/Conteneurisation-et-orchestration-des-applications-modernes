# Conteneurisation et orchestration des applications modernes

Bienvenue sur le portail des ateliers pratiques de la formation ib Cegos **Conteneurisation et orchestration des applications modernes – La synthèse** (réf. MG918, 2 jours, 70 % de pratique).
Une même application fil rouge, **Padel365**, passe de la VM installée à la main au conteneur, à Kubernetes, puis au CaaS : à chaque étape, vous mesurez ce que la technologie apporte, et ce qu'elle coûte.

---

## Le fil rouge : Padel365

Padel365 gère les joueurs, les matchs et le classement d'un club de padel. Elle est volontairement simple : on étudie l'architecture et l'hébergement, pas le code métier.

```text
web (React + Nginx) ──/api──> api (Spring Boot, Java 21) ──> PostgreSQL 17
```

`GET /api/version` affiche la version et le commit en service : c'est le témoin de chaque déploiement, d'un atelier à l'autre.

---

## Le parcours

```mermaid
flowchart LR
    A["00 · Environnement"] --> B["01 · Git<br/>Merge Request"]
    B --> C["02 · IaC<br/>Terraform, Ansible"]
    C --> D["03 · Images"]
    D --> E["04 · Réseau<br/>Compose"]
    E --> F["05 · CI<br/>registre"]
    F --> G["06 · Kubernetes"]
    G --> H["07 · Exposer<br/>isoler"]
    H --> I["08 · Helm<br/>sidecar"]
    I --> J["09 · Migrer vers Docker<br/>AWS Academy"]
```

| Jour | Module du cours | Ateliers |
| :--- | :--- | :--- |
| Jour 1 · matin | 1 · Concepts introductifs | 00 Environnement · activité 12 facteurs (en salle) · 01 Workflow Git · 02 Infrastructure as Code (Terraform, Ansible) |
| Jour 1 · après-midi | 2 · Conteneurs | 03 Images Docker · 04 Réseau, stockage et Compose · 05 CI GitLab et registre |
| Jour 2 · matin | 3 · Orchestration | 06 Kubernetes déploie et répare · 07 Exposer, configurer, isoler |
| Jour 2 · après-midi | 3 · Composants complémentaires, 4 · Service de conteneurisation | 08 Helm et sidecar · 09 Migrer vers Docker et Amazon ECR (AWS Academy) |

[:octicons-arrow-right-24: Voir le détail des ateliers](labs/index.md){ .md-button .md-button--primary }

---

## L'environnement

Tout se passe dans le navigateur, sur **AWS Academy** :

* **votre** poste de travail `bootstrap` et **votre** cluster Kubernetes de 3 nœuds, créés en une commande depuis AWS CloudShell ;
* l'**usine partagée** du formateur : GitLab, son registre d'images et un GitLab Runner.

Commencez par l'[Atelier 00](labs/00-installation-cluster-cloudshell.md).
