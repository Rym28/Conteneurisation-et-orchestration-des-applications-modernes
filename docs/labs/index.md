# Vue d'Ensemble des Travaux Pratiques

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Un parcours construit sur le programme officiel</strong></p>

Les onze ateliers suivent, dans l'ordre, les **4 chapitres** du programme MG918 et servent ses **3 objectifs**. L'application fil rouge **Padel365** passe de la VM installée à la main au conteneur, à Kubernetes, puis au CaaS : chaque atelier règle le problème laissé par le précédent. Ils occupent 70 % des deux jours de formation.

</div>

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Des ateliers qui se reprennent</strong></p>

Chaque atelier part de l'environnement de l'Atelier 00 et d'une branche de Padel365, et propose un encadré **« Repartez de zéro »** : vous pouvez reprendre un atelier sans avoir terminé le précédent.

</div>

---

## Les objectifs de la formation

| | Objectif officiel | Ateliers qui le servent |
| :---: | :--- | :--- |
| **O1** | **Comprendre** les principes fondamentaux de la conteneurisation et le modèle Container as a Service (CaaS) | 01, 02, 03, 04, 06, 09 |
| **O2** | **Évaluer** les bénéfices et les impacts des architectures microservices, sur le plan technique et organisationnel | 01, 05, 08, 10 |
| **O3** | **Situer** les acteurs majeurs et les usages actuels : Docker, Kubernetes, offres cloud et on-premise, serverless | 03, 05, 06, 07, 08, 09, 10 |

Objectif final : **savoir choisir et justifier une architecture à base de conteneurs**, ce que demande l'Atelier 10.

---

## Le fil conducteur

```mermaid
flowchart LR
    subgraph C1["Chapitre 1 · Concepts introductifs"]
        A01["01 · 12 facteurs<br/>et élasticité"] --> A02["02 · IaC,<br/>VM contre conteneur"]
    end
    subgraph C2["Chapitre 2 · Conteneurs"]
        A03["03 · Images<br/>Docker"] --> A04["04 · Réseau, stockage,<br/>Compose"] --> A05["05 · CI et<br/>registre"]
    end
    subgraph C3["Chapitre 3 · Orchestration"]
        A06["06 · Kubernetes<br/>déploie, répare"] --> A07["07 · Exposer, configurer,<br/>isoler"] --> A08["08 · Helm<br/>et sidecar"]
    end
    subgraph C4["Chapitre 4 · Service de conteneurisation"]
        A09["09 · CaaS<br/>Knative"] --> A10["10 · Étude de cas"]
    end
    A00["00 · Environnement"] --> A01
    A02 --> A03
    A05 --> A06
    A08 --> A09
```

| Atelier | Le problème de départ | Ce que fait l'atelier | Le problème qu'il laisse |
| :---: | :--- | :--- | :--- |
| **00** | Pas d'environnement | Poste `bootstrap`, cluster de 3 nœuds, usine GitLab | Padel365 tourne encore sur la VM du fondateur |
| **01** | L'application est-elle prête pour le cloud ? | Audit des 12 facteurs ; *pets* ou *cattle*, services managés | Les serveurs eux-mêmes sont installés à la main |
| **02** | Des serveurs « soignés » à la main | Créer, configurer, faire dériver et détruire des VM **en code** ; les comparer à un conteneur | L'application s'installe encore différemment sur chaque machine |
| **03** | « Ça marche sur mon poste » | Architecture de Docker, Dockerfile multi-stage, cache, registre | Trois composants doivent se trouver et garder leurs données |
| **04** | Une image seule ne sert à rien | Réseau, volume, Docker Compose | Les images sont construites à la main, sans tests |
| **05** | Qui construit l'image qui part en recette ? | Pipeline GitLab CI : tests, image taguée par commit, régression bloquée | Un seul hôte Docker : ni réparation, ni montée en charge |
| **06** | Le passage à la télévision | Kubernetes : déclarer, réparer, mettre à l'échelle, livrer sans coupure | Joignable par un tunnel, mot de passe en clair, base ouverte |
| **07** | Publier, régler, protéger | Gateway API, ConfigMap et Secret, NetworkPolicy | Trois manifestes et des `patch` à rejouer par environnement |
| **08** | Un déploiement par environnement | Chart Helm `dev` / `prod`, sidecar, vers le service mesh | Un cluster à opérer, des pods payés la nuit |
| **09** | Faut-il opérer soi-même ? | CaaS avec Knative : une commande, scale-to-zero, révisions | Quelle plateforme choisir, pour quel cas ? |
| **10** | Le comité d'architecture | Étude de cas, grille de choix, décision écrite (ADR) | – |

---

## Couverture du programme

| Chapitre du programme | Point du programme | Atelier | En cours |
| :--- | :--- | :---: | :---: |
| **1 · Concepts introductifs** | Besoins métiers : agilité, déploiement rapide, portabilité, mise à l'échelle, reproductibilité | 01 | ✓ |
| | Applications en 12 facteurs ; applications cloud natives | 01 | ✓ |
| | CI/CD | 05 | ✓ |
| | SaaS, PaaS, IaaS ; stockage, bases de données, files d'attente | 01 | ✓ |
| | Architecture élastique : « pets » et « cattle » | 01, 02 | ✓ |
| | Infrastructure as Code et gestion de configuration (Terraform / OpenTofu, Ansible) | 02 | ✓ |
| | Conteneurs vs machines virtuelles | 02 | ✓ |
| **2 · Conteneurs** | Concepts et architecture de Docker | 03 | ✓ |
| | Gestion du réseau et du stockage | 04 | ✓ |
| | Automatisation avec Dockerfile et Docker Compose | 03, 04 | ✓ |
| | Intégration avec la CI (GitLab CI, GitHub Actions, Jenkins) et les registres | 03, 05 | ✓ |
| | Reproductibilité, mise à l'échelle, agilité, évolutivité | 04, 05 | ✓ |
| | Organisation des équipes de développement et d'infrastructure | 05 | ✓ |
| **3 · Orchestration** | Concepts et architecture de Kubernetes ; nodes, pods, labels | 06 | ✓ |
| | Services, Ingress Controller, load balancer | 07 | ✓ |
| | Gestion de la configuration et des secrets (ConfigMap, Vault) | 07 | ✓ |
| | Composants complémentaires : Helm, sidecar proxy | 08 | ✓ |
| | Service discovery et service mesh (Istio, Cilium) | 07, 08 (DNS, NetworkPolicy, sidecar) | ✓ |
| **4 · Service de conteneurisation** | Container as a Service dans le cloud (Cloud Run, Azure Container Apps, AWS) et sur site (Knative, OpenFaaS) | 09 | ✓ |
| | Offres Kubernetes on-premise (VMware, Rancher, OpenShift) | 10 | ✓ |
| | Évolution vers le serverless | 09, 10 | ✓ |

---

## Comment utiliser les encadrés ?

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Les fichiers à compléter contiennent des `???` : vous écrivez la solution, vous ne la copiez pas.

---

## Jour 1 : des besoins métiers aux conteneurs

| Atelier | Titre | Notions clés |
| :---: | :--- | :--- |
| **[00](00-installation-cluster-cloudshell.md)** | **Préparer l'environnement** | AWS CloudShell, `bootstrap`, cluster kubeadm de 3 nœuds, usine partagée (GitLab, registre, runner), jeton GitLab |
| **[01](01-douze-facteurs-elasticite.md)** | **12 facteurs et élasticité** | Audit 12 facteurs, application sans état, « pets » et « cattle », IaaS / PaaS / CaaS / SaaS, services managés |
| **[02](02-iac-opentofu-ansible.md)** | **Infrastructure as Code, puis conteneur contre VM** | OpenTofu (`plan`, `apply`, état chiffré, dérive, `destroy`), Ansible idempotent ; noyau partagé, namespaces, cgroups |
| **[03](03-images-docker.md)** | **Images Docker** | `dockerd` / containerd / shim, Dockerfile multi-stage, non-root, cache des couches, registre, digest |
| **[04](04-reseau-stockage-compose.md)** | **Réseau, stockage et Compose** | Réseau bridge et DNS, volumes, Docker Compose, limites d'un hôte unique |
| **[05](05-ci-gitlab-registre.md)** | **CI GitLab et registre** | `.gitlab-ci.yml`, stages, runner, variables prédéfinies, image taguée par commit, régression bloquée |

## Jour 2 : orchestrer, packager, consommer

| Atelier | Titre | Notions clés |
| :---: | :--- | :--- |
| **[06](06-kubernetes-deployer-reparer.md)** | **Kubernetes déploie et répare** | Plan de contrôle, pods, labels, Deployment, auto-réparation, requests, rolling update, `rollout undo` |
| **[07](07-exposer-configurer-isoler.md)** | **Exposer, configurer, isoler** | ClusterIP, NodePort, DNS, Gateway API (Traefik), ConfigMap, Secret, NetworkPolicy |
| **[08](08-helm-packager.md)** | **Helm et sidecar** | Chart, values, `template`, `lint`, release, `upgrade`, `rollback`, `dev` / `prod`, sidecar, service mesh |
| **[09](09-caas-knative.md)** | **CaaS avec Knative** | Service Knative, révisions, scale-to-zero, démarrage à froid, trafic 90/10 |
| **[10](10-etude-de-cas-architecture.md)** | **Étude de cas** | Grille de choix, microservices, legacy, décision d'architecture (ADR) en merge request |

---

## Pour aller plus loin : ateliers AWS Academy

Votre formateur peut vous inscrire à un cours AWS Academy pour prolonger les ateliers sur les services de conteneurs d'AWS :

| Proposition | Atelier AWS Academy | Lien avec la formation |
| :---: | :--- | :--- |
| **1** | **Migrating a Web Application to Docker Containers** | Prolonge les Ateliers 03 et 04 : conteneuriser une application existante. |
| **2** *(optionnel)* | **Running Containers on a Managed Service** | Prolonge l'Atelier 09 : un service de conteneurs managé dans le cloud. |

---

## Prérequis techniques

Un navigateur suffit : tout se passe sur AWS Academy. Commencez par l'[Atelier 00](00-installation-cluster-cloudshell.md).
