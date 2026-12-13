# Conteneurisation et orchestration des applications modernes – La synthèse (MG918)

> **Formatrice :** Rym Regaieg
> **Application fil rouge :** *Padel365* (React + Nginx, Spring Boot 4 / Java 21, PostgreSQL 17)
> **Format :** 2 jours (14 h), 70 % de pratique, sur AWS Academy

---

## Support en ligne

Tout le contenu de la formation est publié sur le site :
**<https://formation-conteneurisation-et-orchestration-des-applicatio.pages.dev/>**

---

## Contenu du dépôt

| Dossier | Contenu |
| :--- | :--- |
| `labs/` | Les ateliers : énoncés (`README.md`), scripts d'installation et Terraform du cluster (atelier 00) |
| `docs/` | Sources du site de formation (MkDocs) |

### Ateliers

| # | Jour | Atelier |
| :---: | :---: | :--- |
| 00 | 1 | Préparer l'environnement : `bootstrap`, cluster et usine (GitLab, registre, runner) |
| 01 | 1 | Workflow collaboratif avec Git : branche, commit, Merge Request, revue |
| 02 | 1 | Infrastructure as Code : Terraform (partie 1), puis Ansible (partie 2) |
| 03 | 1 | Images Docker : architecture, Dockerfile multi-stage, cache, registre |
| 04 | 1 | Réseau, stockage et Docker Compose |
| 05 | 1 | Intégration continue : GitLab CI et registre d'images (partie 1), puis la même CI avec Jenkins (partie 2, facultative) |
| 06 | 2 | Kubernetes déploie, répare et met à l'échelle |
| 07 | 2 | Exposer (Gateway API), configurer (ConfigMap, Secret) et isoler (NetworkPolicy) |
| 08 | 2 | Composants complémentaires : Helm et sidecar |
| 09 | 2 | Migrer une application web vers des conteneurs et Amazon ECR (lab AWS Academy) |

---

## Consulter le site en local (facultatif)

```bash
pip install mkdocs-material pymdown-extensions
python -m mkdocs serve   # http://127.0.0.1:8000
```
