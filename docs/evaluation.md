# Évaluation des Acquis

Conformément au programme de la formation **MG918 « Conteneurisation et orchestration des applications modernes – La synthèse »**, votre progression est évaluée à trois moments :

| Moment | Support | Durée |
| :--- | :--- | :--- |
| Début du Jour 1 | Test de positionnement (lien communiqué par le formateur) | 5 min |
| Chaque atelier | Critères de validation (checklist en fin d'énoncé) et questions « À vous de répondre » | en continu |
| Fin du Jour 2 | Restitution de l'étude de cas (Atelier 10), puis QCM ci-dessous et évaluation à chaud | 20 min |

---

## QCM de fin de formation

Une seule bonne réponse par question. Le formateur donne la correction en séance.

1. Quel facteur des « 12 facteurs » impose de lire la configuration dans l'environnement ?
    a) II Dépendances · b) III Configuration · c) VI Processus · d) XI Journaux
2. Qu'est-ce qu'un conteneur partage avec son hôte, contrairement à une VM ?
    a) le disque · b) le noyau · c) l'adresse IP · d) l'utilisateur root
3. Quel mécanisme du noyau Linux limite la mémoire d'un conteneur ?
    a) les namespaces · b) les cgroups · c) seccomp · d) chroot
4. Pourquoi une image multi-stage est-elle plus petite ?
    a) elle est compressée · b) l'image finale ne contient que ce qui sert à l'exécution · c) elle n'a pas de couches · d) elle est construite par la CI
5. Pourquoi taguer une image par le commit plutôt que par `latest` ?
    a) c'est plus court · b) pour savoir exactement quel code tourne et pouvoir revenir en arrière · c) le registre l'exige · d) pour accélérer le téléchargement
6. Que fait `tofu plan` ?
    a) crée l'infrastructure · b) montre ce qui serait créé, modifié ou détruit, sans rien changer · c) détruit l'infrastructure · d) configure les serveurs
7. Quel composant de Kubernetes choisit le nœud d'un nouveau pod ?
    a) kubelet · b) kube-proxy · c) scheduler · d) etcd
8. Comment un Service Kubernetes retrouve-t-il ses pods ?
    a) par leur adresse IP · b) par leur nom · c) par un sélecteur d'étiquettes · d) par leur nœud
9. Un pod reste `Pending` avec `Insufficient cpu`. Pourquoi ?
    a) l'image est introuvable · b) aucun nœud n'a assez de CPU **réservable** pour ses requests · c) le conteneur a planté · d) la sonde de vie échoue
10. Dans la Gateway API, quel objet écrit l'équipe applicative ?
    a) GatewayClass · b) Gateway · c) HTTPRoute · d) CRD
11. Un Secret Kubernetes est-il chiffré par défaut ?
    a) oui, en AES · b) non, il est encodé en base64 · c) oui, par le kubelet · d) seulement dans Helm
12. Que permet `helm rollback` ?
    a) supprimer un chart · b) réinstaller une révision précédente de la release · c) revenir au commit précédent dans Git · d) annuler un `kubectl apply`
13. Quel est le principal inconvénient de la mise à l'échelle jusqu'à zéro ?
    a) le coût · b) le démarrage à froid · c) la perte des données · d) l'absence de TLS
14. Quel projet apporte l'expérience « Cloud Run » sur un cluster Kubernetes on-premise ?
    a) Helm · b) Knative · c) Calico · d) Traefik
15. Une équipe de 5 développeurs, sans administrateur, lance un service au trafic irrégulier : quelle plateforme privilégier en premier ?
    a) Kubernetes auto-géré · b) Kubernetes on-premise · c) CaaS (Cloud Run, Container Apps, ECS Fargate) · d) VM + Docker
