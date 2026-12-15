# Vue d'Ensemble des Travaux Pratiques

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Un parcours construit sur le programme officiel</strong></p>

Les dix ateliers suivent, dans l'ordre, les **4 chapitres** du programme MG918 et servent ses **3 objectifs**. L'application fil rouge **Padel365** passe de la VM installée à la main au conteneur, à Kubernetes, puis au CaaS : chaque atelier règle le problème laissé par le précédent. Ils occupent 70 % des deux jours de formation.

</div>

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Des ateliers qui se reprennent</strong></p>

Chaque atelier part de l'environnement de l'Atelier 00 et d'une branche de Padel365, et propose un encadré **« Repartez de zéro »** : vous pouvez reprendre un atelier sans avoir terminé le précédent.

</div>

---

## Les objectifs de la formation

| | Objectif officiel | Ateliers qui le servent |
| :---: | :--- | :--- |
| **O1** | **Comprendre** les principes fondamentaux de la conteneurisation et le modèle Container as a Service (CaaS) | 02, 03, 04, 06, 09 |
| **O2** | **Évaluer** les bénéfices et les impacts des architectures microservices, sur le plan technique et organisationnel | 01, 02, 05, 08, 10 |
| **O3** | **Situer** les acteurs majeurs et les usages actuels : Docker, Kubernetes, offres cloud et on-premise, serverless | 03, 05, 06, 07, 08, 09 |

Objectif final : **savoir choisir et justifier une architecture à base de conteneurs**.

---

## Le fil conducteur

```mermaid
flowchart LR
    subgraph C1["Chapitre 1 · Concepts introductifs"]
        AG["01 · Git,<br/>Merge Request"] --> A01["02 · IaC,<br/>Terraform et Ansible"]
    end
    subgraph C2["Chapitre 2 · Conteneurs"]
        A02["03 · Images<br/>Docker"] --> A03["04 · Réseau, stockage,<br/>Compose"] --> A04["05 · CI et<br/>registre"]
    end
    subgraph C3["Chapitre 3 · Orchestration"]
        A05["06 · Kubernetes<br/>déploie, répare"] --> A06["07 · Exposer, configurer,<br/>isoler"] --> A07["08 · Helm<br/>et sidecar"]
    end
    subgraph C4["Chapitre 4 · Service de conteneurisation"]
        A08["09 · Migrer vers Docker<br/>AWS Academy"]
    end
    A00["00 · Environnement"] --> AG
    A01 --> A02
    A04 --> A05
    A07 --> A08
```

| Atelier | Le problème de départ | Ce que fait l'atelier | Le problème qu'il laisse |
| :---: | :--- | :--- | :--- |
| **00** | Pas d'environnement | Poste `bootstrap`, cluster de 3 nœuds, usine GitLab | Padel365 tourne encore sur la VM du fondateur |
| **01** | Chacun modifie le code dans son coin | Branche par évolution, commit, *Merge Request* relue par un collègue | Les serveurs sont encore installés à la main |
| **02** | Des serveurs « soignés » à la main | Créer, configurer, faire dériver et détruire des VM **en code** ; les comparer à un conteneur | L'application s'installe encore différemment sur chaque machine |
| **03** | « Ça marche sur mon poste » | Architecture de Docker, Dockerfile multi-stage, cache, registre | Trois composants doivent se trouver et garder leurs données |
| **04** | Une image seule ne sert à rien | Réseau, volume, Docker Compose | Les images sont construites à la main, sans tests |
| **05** | Qui construit l'image qui part en recette ? | Pipeline GitLab CI : tests, image taguée par commit, régression bloquée | Un seul hôte Docker : ni réparation, ni montée en charge |
| **06** | Le passage à la télévision | Kubernetes : déclarer, réparer, mettre à l'échelle, livrer sans coupure | Joignable par un tunnel, mot de passe en clair, base ouverte |
| **07** | Publier, régler, protéger | Gateway API, ConfigMap et Secret, NetworkPolicy | Trois manifestes et des `patch` à rejouer par environnement |
| **08** | Un déploiement par environnement | Chart Helm `dev` / `prod`, sidecar, vers le service mesh | Un cluster à opérer, des pods payés la nuit |
| **09** | Une application encore installée à la main sur des VM, chez un client | Lab AWS Academy : Dockerfile, image, conteneurs, registre managé Amazon ECR | Opérer sa plateforme ou consommer un service : laquelle choisir ? |

---

## Couverture du programme

| Chapitre du programme | Point du programme | Atelier | En cours |
| :--- | :--- | :---: | :---: |
| **1 · Concepts introductifs** | Besoins métiers : agilité, déploiement rapide, portabilité, mise à l'échelle, reproductibilité | activité du module 1, 02 | ✓ |
| | Applications en 12 facteurs ; applications cloud natives | activité du module 1 (en salle), reprise à l'Atelier 07 | ✓ |
| | CI/CD | 01, 05 | ✓ |
| | SaaS, PaaS, IaaS ; stockage, bases de données, files d'attente | activité du module 1 (en salle) | ✓ |
| | Architecture élastique : « pets » et « cattle » | activité du module 1, 02 | ✓ |
| | Infrastructure as Code et gestion de configuration (Terraform / OpenTofu, Ansible) | 02 | ✓ |
| | Conteneurs vs machines virtuelles | – (apport du module 1) | ✓ |
| **2 · Conteneurs** | Concepts et architecture de Docker | 03 | ✓ |
| | Gestion du réseau et du stockage | 04 | ✓ |
| | Automatisation avec Dockerfile et Docker Compose | 03, 04 | ✓ |
| | Intégration avec la CI (GitLab CI, GitHub Actions, Jenkins) et les registres | 03, 05 (partie 2 facultative : Jenkins) | ✓ |
| | Reproductibilité, mise à l'échelle, agilité, évolutivité | 04, 05 | ✓ |
| | Organisation des équipes de développement et d'infrastructure | 01, 05 | ✓ |
| **3 · Orchestration** | Concepts et architecture de Kubernetes ; nodes, pods, labels | 06 | ✓ |
| | Services, Ingress Controller, load balancer | 07 | ✓ |
| | Gestion de la configuration et des secrets (ConfigMap, Vault) | 07 | ✓ |
| | Composants complémentaires : Helm, sidecar proxy | 08 | ✓ |
| | Service discovery et service mesh (Istio, Cilium) | 07, 08 (DNS, NetworkPolicy, sidecar) | ✓ |
| **4 · Service de conteneurisation** | Container as a Service dans le cloud (Cloud Run, Azure Container Apps, AWS) et sur site (Knative, OpenFaaS) | 09 (registre managé ECR) + apport du module 4 | ✓ |
| | Offres Kubernetes on-premise (VMware, Rancher, OpenShift) | – (apport du module 4) | ✓ |
| | Évolution vers le serverless | – (apport du module 4) | ✓ |

---

## Comment utiliser les encadrés ?

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Les fichiers à compléter contiennent des `???` : vous écrivez la solution, vous ne la copiez pas.
* Chaque atelier est **indépendant** : il commence par la commande `atelier <numéro>`, qui prépare tout ce dont il a besoin, même si vous n'avez pas fait les précédents.

---

## Jour 1 : des besoins métiers aux conteneurs

| Atelier | Titre | Notions clés |
| :---: | :--- | :--- |
| **[00](00-installation-cluster-cloudshell.md)** | **Préparer l'environnement** | AWS CloudShell, `bootstrap`, cluster kubeadm de 3 nœuds, usine partagée (GitLab, registre, runner), jeton GitLab |
| **[01](01-git-workflow-collaboratif.md)** | **Workflow collaboratif avec Git** | `clone`, branche de fonctionnalité, `commit`, `push`, Merge Request, revue de code, branche de départ `pratique-2.1-depart` |
| **02** | **Infrastructure as Code avec Terraform et Ansible** | [Partie 1](02-1-terraform.md) : Terraform (compléter le code, `plan`, `apply`, état, dérive) · [Partie 2](02-2-ansible.md) : Ansible idempotent, `destroy` |
| **[03](03-images-docker.md)** | **Images Docker** | `dockerd` / containerd / shim, Dockerfile multi-stage, non-root, cache des couches, registre, digest |
| **[04](04-reseau-stockage-compose.md)** | **Réseau, stockage et Compose** | Réseau bridge et DNS, volumes, Docker Compose, limites d'un hôte unique |
| **05** | **Intégration continue : GitLab CI, puis Jenkins** | [Partie 1](05-1-gitlab-ci.md) : `.gitlab-ci.yml`, stages, runner, variables prédéfinies, image taguée par commit, régression bloquée · [Partie 2, facultative](05-2-jenkins.md) : `Jenkinsfile` déclaratif, job multibranche, webhook GitLab, `withCredentials`, comparaison avec GitLab CI |

## Jour 2 : orchestrer, packager, consommer

| Atelier | Titre | Notions clés |
| :---: | :--- | :--- |
| **06** | **Kubernetes déploie et répare** | [Partie 1](06-1-kubernetes-deployer-reparer.md) : plan de contrôle, pods, labels, Deployment, auto-réparation, requests · [Partie 2](06-2-kubernetes-livrer-decouper.md) : rolling update, `rollout undo`, panne isolée, composants indépendants |
| **[07](07-exposer-configurer-isoler.md)** | **Exposer, configurer, isoler** | ClusterIP, NodePort, DNS, Gateway API (Traefik), ConfigMap, Secret, NetworkPolicy |
| **[08](08-helm-packager.md)** | **Helm et sidecar** | Chart, values, `template`, `lint`, release, `upgrade`, `rollback`, `dev` / `prod`, sidecar, service mesh |
| **[09](09-migrer-docker-aws-academy.md)** | **Migrer une application web vers des conteneurs (AWS Academy)** | Dockerfile, `docker build` / `run` / `exec`, Amazon ECR, `aws ecr get-login-password`, `docker push` |

---

## Pour aller plus loin : ateliers AWS Academy

Votre formateur peut vous inscrire à un cours AWS Academy pour prolonger les ateliers sur les services de conteneurs d'AWS :

| Proposition | Atelier AWS Academy | Lien avec la formation |
| :---: | :--- | :--- |
| *(optionnel)* | **Running Containers on a Managed Service** | Prolonge l'Atelier 09 (lui-même un lab AWS Academy) : faire tourner l'image sur un service de conteneurs managé. |

---

## Prérequis techniques

Un navigateur suffit : tout se passe sur AWS Academy. Commencez par l'[Atelier 00](00-installation-cluster-cloudshell.md).
