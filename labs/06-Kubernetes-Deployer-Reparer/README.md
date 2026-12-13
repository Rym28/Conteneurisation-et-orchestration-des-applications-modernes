# Atelier 06 : Kubernetes déploie, répare et met à l'échelle

### Objectifs Pédagogiques :
* **Identifier** sur un cluster réel les composants du plan de contrôle (API Server, etcd, scheduler, controller-manager) et des nœuds (kubelet, kube-proxy, containerd).
* **Déployer** Padel365 à partir de manifestes déclaratifs, et **relier** pods, Deployment et Service par leurs **étiquettes**.
* **Observer** la réconciliation : un pod supprimé est recréé, une mise à l'échelle est tenue, un pod qui ne trouve pas de place reste en attente.
* **Livrer** une nouvelle version sans coupure, **subir** une livraison défectueuse et **revenir en arrière** en une commande.
* **Évaluer** ce qu'apporte et ce que coûte le découpage d'une application en services : panne isolée, livraison et mise à l'échelle indépendantes.

> Programme MG918 : chapitre 3 « Orchestration » (concepts et architecture de Kubernetes ; nodes, pods, labels ; mise à l'échelle) · Objectifs « Comprendre les principes fondamentaux de la conteneurisation », « Évaluer les bénéfices et les impacts des architectures microservices » et « Situer les acteurs majeurs et les usages actuels »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) : `ssh bootstrap`, cluster `k8s-control`, `k8s-worker-1`, `k8s-worker-2` à l'état `Ready`.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab (portée `read_registry`).
* **Images :** `api` et `web` en versions `1.4.0` et `1.4.1`, publiées par le formateur dans le registre de l'usine.
* **Branche :** `main`, dossier `k8s/` (manifestes écrits « à la main »).
* Vous aurez besoin de **deux** terminaux `bootstrap` (deux onglets CloudShell, `ssh bootstrap` dans chacun).
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

Fin du jour 1 : Padel365 tient en trois images, construites par la CI. Mais elle tourne sur **un seul hôte Docker** : aucun redémarrage automatique, des mises à jour avec coupure, et samedi, Padel365 passe à la télévision, avec dix fois plus de visiteurs.

Il faut un chef d'orchestre qui **place** les conteneurs sur les machines, les **répare**, les **multiplie** quand le trafic monte et les **met à jour** sans coupure. Ce chef d'orchestre, c'est Kubernetes : on ne lui dit pas quoi faire, on lui **déclare l'état voulu**, et ses contrôleurs rapprochent sans cesse l'état réel de cet état voulu.

```text
kubectl apply -f k8s/  ──►  API Server ──► etcd (état voulu)
                                 │
              scheduler (où ?) ◄─┴─► controller-manager (combien ?)
                                 │
          k8s-worker-1 / k8s-worker-2 : kubelet ──► containerd ──► pods padel365-api, -web, -db
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses.
* Une commande déjà vue n'est plus donnée : retrouvez-la, ou ouvrez l'**indice**. `kubectl <commande> --help` donne toujours des exemples.
* Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, vérifiez le cluster et mettez Padel365 à jour sur `main`.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Les trois nœuds doivent être Ready (sinon : relancez le cluster, « Reprendre le travail » de l'Atelier 00)
kubectl get nodes
# Prépare le terminal pour cet atelier (Padel365 à jour sur main, cluster libre)
atelier 06
```

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 06</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Elle place le dépôt sur la branche de départ `main`, à jour.
4. Elle supprime ce que les Ateliers 06 à 08 ont pu laisser dans le cluster (namespaces `padel365`, `padel365-dev`, `padel365-prod`) : vous partez d'un cluster libre.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Supprime le namespace de l'atelier et tout ce qu'il contient
kubectl delete namespace padel365 --wait=true
```

Puis reprenez l'exercice 2.

</details>

---

## Exercice 1 : Visiter le cluster

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Le **plan de contrôle** (API Server, etcd, scheduler, controller-manager) tourne lui-même… dans des pods, sur `k8s-control`.
* Chaque nœud exécute un **kubelet**, un **kube-proxy** et un moteur de conteneurs : ici **containerd**, sans Docker.

</div>

**À faire :** affichez les nœuds en détail, puis les pods du système.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Nœuds : rôle, version, adresse interne, moteur de conteneurs
kubectl get nodes -o wide
# Les pods du système et le nœud où ils tournent
kubectl get pods -n kube-system -o wide
# Le réseau des pods (Calico), installé dans son propre namespace
kubectl get pods -n calico-system -o wide
# Capacité d'un nœud de travail : processeurs, mémoire, nombre maximal de pods
kubectl describe node k8s-worker-1 | grep -A6 "^Capacity"
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Retrouvez dans la liste les quatre composants du plan de contrôle vus en cours. Sur quel nœud tournent-ils tous ?
2. Quel moteur de conteneurs indique la colonne `CONTAINER-RUNTIME` ? Docker est-il installé sur les nœuds ?
3. Quels pods tournent sur **chaque** nœud ? À quoi servent-ils ?
4. Si `k8s-control` s'arrête, les pods déjà lancés sur les workers s'arrêtent-ils ? Que ne peut-on plus faire ?

</div>

---

## Exercice 2 : Déployer Padel365

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un **namespace** isole les objets d'une application ; un **Secret** de type registre permet aux nœuds de télécharger des images privées.
* Le **Deployment** maintient N pods identiques ; le **Service** les retrouve par une **étiquette**, jamais par une adresse IP.

</div>

### Étape 1 : Lire les manifestes

**À faire :** lisez le manifeste de l'API, puis listez les objets de Padel365.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le Deployment et le Service de l'API
cat k8s/api.yaml
# Les types d'objets de tous les manifestes
grep -n "kind:" k8s/*.yaml
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelle étiquette porte le modèle de pod de l'API ? Quel champ du Service la cible ? Et quel champ du Deployment ?
2. À quoi sert la `readinessProbe` ? Que fait Kubernetes d'un pod qui n'est pas « prêt » ?

</div>

### Étape 2 : Préparer le namespace

**À faire :** créez le namespace `padel365`, faites-en le namespace par défaut de `kubectl`, puis donnez au cluster l'accès au registre privé.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Crée le namespace et en fait le namespace par défaut de kubectl
kubectl create namespace padel365
kubectl config set-context --current --namespace=padel365
# Lit votre jeton GitLab sans l'afficher (collez-le, puis Entrée)
read -rsp "Jeton GitLab : " JETON
# Secret d'accès au registre de l'usine
kubectl create secret docker-registry gitlab-registry --docker-server=$REGISTRE --docker-username=<prenom> --docker-password="$JETON"
# Tout pod du namespace utilisera ce secret pour télécharger ses images
kubectl patch serviceaccount default -p '{"imagePullSecrets": [{"name": "gitlab-registry"}]}'
```

### Étape 3 : Appliquer et suivre

Les manifestes citent un registre d'exemple, `registry.usine.local`. Remplacez-le par celui de l'usine dans les trois fichiers (`atelier` rangera ces modifications au prochain atelier).

**À faire :** appliquez les manifestes, puis suivez le démarrage des pods et leur répartition sur les nœuds.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Remplace, dans les trois manifestes, le registre d'exemple par celui de l'usine
sed -i "s#registry.usine.local#$REGISTRE#" k8s/*.yaml
# Vérifie les images obtenues
grep image: k8s/*.yaml
# Envoie tous les manifestes du dossier au cluster
kubectl apply -f k8s/
# Suit les pods en continu, avec leur nœud (Ctrl+C quand tout est Running et 1/1)
kubectl get pods -o wide --watch
```

L'API attend la base : elle peut redémarrer une ou deux fois (`RESTARTS`) avant d'être prête, en une à deux minutes.

<details class="tip" markdown>
<summary><strong>Indice : un pod reste en erreur</strong></summary>

* `ErrImagePull` / `ImagePullBackOff` : `kubectl describe pod <pod>` donne la raison en bas (*Events*). `unauthorized` : le secret ou le `patch` de l'étape 2 manque ou contient un jeton erroné ; corrigez, puis `kubectl delete pod <pod>`. `not found` : le `sed` n'a pas été appliqué (`echo $REGISTRE` vide ?).
* `padel365-db-0` en `Pending` : `kubectl get pvc` ; le volume attend la StorageClass `local-path` (`kubectl get storageclass`).

</details>

### Étape 4 : Étiquettes et Service

**À faire :** affichez les étiquettes des pods, filtrez par étiquette, puis affichez les adresses que le Service de l'API a retenues.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Toutes les étiquettes de chaque pod
kubectl get pods --show-labels
# Seulement les pods portant l'étiquette app=padel365-api, avec leur adresse IP
kubectl get pods -l app=padel365-api -o wide
# Les adresses de pods retenues par le Service padel365-api
kubectl get endpoints padel365-api
```

**À faire :** dans le **second** terminal, ouvrez un tunnel vers le Service du frontend et interrogez l'API à travers lui.

**Terminal `bootstrap` (second terminal), dossier `~`**

```bash
# Tunnel du port 8080 de bootstrap vers le Service du frontend (laisser ouvert)
kubectl port-forward -n padel365 svc/padel365-web 8080:80
```

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Version et début du classement, à travers le frontend puis l'API
curl -s localhost:8080/api/version
curl -s localhost:8080/api/classement | head -c 200
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. L'adresse IP du pod de l'API apparaît-elle dans les `endpoints` du Service ? Écrivez-vous cette adresse quelque part ?
2. Sur quels nœuds tournent les trois pods ? Qui a choisi ?

</div>

---

## Exercice 3 : Réparer et mettre à l'échelle

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* On ne soigne plus un conteneur : un pod disparu est **remplacé** (le bétail du module 1).
* La place se réserve par les **requests** : quand plus aucun nœud n'a la place, le pod attend (`Pending`).

</div>

### Étape 1 : Supprimer, multiplier

**À faire :** dans le second terminal, arrêtez le tunnel (`Ctrl+C`) et surveillez les pods de l'API. Dans le premier, passez l'API à 3 répliques, puis supprimez **tous** ses pods d'un coup.

**Terminal `bootstrap` (second terminal), dossier `~`**

```bash
# Suit les pods de l'API et leur nœud (laisser ouvert)
kubectl get pods -l app=padel365-api -o wide --watch
```

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Demande 3 répliques de l'API
kubectl scale deploy/padel365-api --replicas=3
# Supprime tous les pods de l'API, sans attendre la fin de leur arrêt
kubectl delete pod -l app=padel365-api --wait=false
# Le Deployment
kubectl get deploy padel365-api
# Le ReplicaSet qu'il pilote
kubectl get rs -l app=padel365-api
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Que montre le second terminal après la suppression ? Combien de temps l'API est-elle restée sans aucun pod prêt ?
2. Qui a recréé les pods : le Deployment, le ReplicaSet, ou le kubelet ? Qui a choisi leur nœud ?
3. Combien d'adresses le Service retient-il maintenant ? (Commande de l'exercice 2.)

</div>

### Étape 2 : Plus de place (démonstration du formateur)

Le formateur montre cette étape au tableau ; si vous êtes en avance, refaites-la.

**À faire :** demandez 20 répliques de l'API, comptez les pods en attente, puis lisez pourquoi l'un d'eux ne démarre pas.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Demande 20 répliques
kubectl scale deploy/padel365-api --replicas=20
# Attend 10 secondes
sleep 10
# Les pods de l'API en attente de placement (STATUS Pending) : comptez-les
kubectl get pods --field-selector=status.phase=Pending
# Raison de l'attente : remplacez <pod> par le nom d'un pod Pending, puis lisez la fin (Events)
kubectl describe pod <pod>
# Ce qui est déjà réservé sur un nœud de travail
kubectl describe node k8s-worker-1 | grep -A8 "Allocated resources"
# Ce qui empêche les pods applicatifs d'aller sur k8s-control
kubectl describe node k8s-control | grep Taints
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelle ressource manque (`Insufficient cpu` ou `memory`) ? Combien de processeur une réplique de l'API **réserve**-t-elle (`k8s/api.yaml`) ?
2. Les pods `Pending` consomment-ils quelque chose ? Que faudrait-il pour qu'ils démarrent ?
3. Pourquoi `k8s-control` ne reçoit-il aucun pod de l'API ?

</div>

**À faire :** revenez à 2 répliques.

<details class="tip" markdown>
<summary><strong>Indice : revenir à 2</strong></summary>

Reprenez la première commande de cette étape, `kubectl scale`, en remplaçant `20` par `2`.

</details>

---

## Exercice 4 : Livrer sans coupure, puis revenir en arrière

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un Deployment met à jour **progressivement** (*rolling update*) : un nouveau pod doit être **prêt** avant qu'un ancien soit arrêté.
* Chaque mise à jour crée une **révision** ; `rollout undo` revient à la précédente en quelques secondes.

</div>

### Étape 1 : Une sonde qui appelle l'API sans arrêt

**À faire :** dans le second terminal, arrêtez le suivi (`Ctrl+C`) et lancez une sonde : un pod qui appelle l'API par son Service deux fois par seconde et affiche le code HTTP.

**Terminal `bootstrap` (second terminal), dossier `~`**

```bash
# Pod jetable qui interroge le Service de l'API en boucle (Ctrl+C pour l'arrêter et le supprimer)
kubectl run sonde --rm -it --restart=Never --image=curlimages/curl:8.11.1 -- \
  sh -c 'while true; do curl -s -o /dev/null -w "%{http_code} " http://padel365-api/api/version; sleep 0.5; done'
```

Une suite de `200` s'affiche : l'API répond.

### Étape 2 : Livrer la version 1.4.1

**À faire :** dans le premier terminal, changez l'image de l'API pour la version `1.4.1`, suivez le déploiement, puis affichez l'historique.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Change l'image du conteneur « api » du Deployment
kubectl set image deploy/padel365-api api=$REGISTRE/padel365/padel365/api:1.4.1
# Note la raison du changement dans l'historique
kubectl annotate deploy/padel365-api kubernetes.io/change-cause="livraison 1.4.1" --overwrite
# Attend la fin du déploiement progressif
kubectl rollout status deploy/padel365-api
# Les révisions du Deployment, et les ReplicaSets (ancien et nouveau)
kubectl rollout history deploy/padel365-api
kubectl get rs -l app=padel365-api -o wide
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. La sonde a-t-elle affiché autre chose que `200` pendant la livraison ?
2. Combien de ReplicaSets existent maintenant ? Combien de pods chacun pilote-t-il ? Pourquoi garder l'ancien ?
3. Avec Docker Compose (Atelier 04), que se serait-il passé pendant cette mise à jour de l'API ?

</div>

### Étape 3 : Une livraison défectueuse

**À faire :** livrez une image qui n'existe pas (tag `1.4.2-introuvable`), observez les pods et la sonde, puis revenez à la révision précédente.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Livre une image introuvable dans le registre
kubectl set image deploy/padel365-api api=$REGISTRE/padel365/padel365/api:1.4.2-introuvable
# Attend 15 secondes
sleep 15
# Les pods de l'API : anciens et nouveau
kubectl get pods -l app=padel365-api
```

<details class="tip" markdown>
<summary><strong>Indice : revenir en arrière</strong></summary>

`kubectl rollout --help` : une sous-commande annule le dernier déploiement. Vérifiez ensuite avec `kubectl rollout status` et l'image du Deployment : `kubectl describe deploy padel365-api | grep Image`.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel statut prend le nouveau pod ? Les anciens pods tournent-ils encore ? La sonde affiche-t-elle des erreurs ?
2. Combien de temps a pris le retour arrière ? Comparez avec le retour arrière d'une application installée à la main sur une VM.

</div>

**À faire :** arrêtez la sonde (`Ctrl+C` dans le second terminal).

---

## Exercice 5 : Découper l'application, ça change quoi ?

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Des composants séparés **tombent**, **montent en charge** et **se livrent** chacun de leur côté : c'est le bénéfice d'une architecture en services.
* En échange, il y a plus d'objets à surveiller, des appels réseau entre services et des équipes à coordonner : c'est son coût.

</div>

### Étape 1 : Une panne isolée

**À faire :** dans le second terminal, rouvrez le tunnel vers le frontend. Dans le premier, arrêtez **toute** l'API (0 réplique), puis interrogez le frontend et l'API à travers lui.

Le tunnel ouvre le port `8080` **sur `bootstrap`**, pas sur votre poste : `http://localhost:8080` ne s'ouvre pas dans votre navigateur. Vérifiez avec `curl` et les codes HTTP.

**Terminal `bootstrap` (second terminal), dossier `~`**

```bash
# Tunnel vers le frontend (laisser ouvert)
kubectl port-forward -n padel365 svc/padel365-web 8080:80
```

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Arrête toutes les répliques de l'API
kubectl scale deploy/padel365-api --replicas=0
# Attend 10 secondes
sleep 10
# Le frontend répond-il encore ? Et l'API, à travers lui ?
curl -s -o /dev/null -w "frontend : %{http_code}\n" localhost:8080/
curl -s -o /dev/null -w "API      : %{http_code}\n" localhost:8080/api/version
```

Résultat attendu : `frontend : 200` et `API      : 502`. Dans un navigateur, la page ressemblerait à ceci (pour l'ouvrir vraiment, voir le NodePort de l'Atelier 07) :

![Ce que montrerait un navigateur pendant la panne de l'API : le frontend Padel365 s'affiche, avec « Erreur 502 » et « API injoignable »](img/atelier06-panne-api.png)

### Étape 2 : Chaque composant à son rythme

**À faire :** relancez l'API avec **3** répliques en gardant **1** frontend, puis affichez, pour chaque composant, son image et son nombre de répliques.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# L'API seule monte à 3 répliques
kubectl scale deploy/padel365-api --replicas=3
# Attend que les 3 répliques soient prêtes
kubectl rollout status deploy/padel365-api
# Image et répliques de chaque composant
kubectl get deploy -o custom-columns=COMPOSANT:.metadata.name,IMAGE:.spec.template.spec.containers[0].image,REPLIQUES:.spec.replicas
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pendant la panne, le frontend répondait-il ? Qu'est-ce que le joueur voyait ? Qu'aurait-il vu avec le bloc unique de la VM ?
2. L'API tourne en 1.4.1 et le frontend en 1.4.0 : est-ce un problème ? Quelle règle faut-il respecter entre services qui évoluent séparément ?
3. Loi de Conway : « une organisation produit des architectures qui copient ses circuits de communication ». Pour une équipe de 5 personnes, découper Padel365 en dix microservices serait-il un bon choix ? Pourquoi ?

</div>

**À faire :** arrêtez le tunnel (`Ctrl+C`). Gardez le namespace `padel365` : l'Atelier 07 en repart.


---

## À retenir

* **Découper** en services isole les pannes et permet de livrer et de dimensionner chaque composant séparément ; le prix : plus d'objets, d'appels réseau et de coordination entre équipes.
* Le **plan de contrôle** (API Server, etcd, scheduler, controller-manager) stocke l'état voulu et le fait respecter ; chaque nœud exécute ses pods par le **kubelet** et **containerd**.
* On **déclare** un état (`kubectl apply`) ; les contrôleurs le maintiennent : un pod supprimé est recréé, une mise à l'échelle est tenue.
* Les **étiquettes** relient tout : le Deployment, le ReplicaSet et le Service retrouvent leurs pods par sélecteur, jamais par adresse IP.
* Les **requests** réservent la place ; quand aucun nœud ne l'a, le pod reste `Pending` : la capacité du cluster se planifie.
* Le **rolling update** livre sans coupure ; une livraison défectueuse ne casse pas le service, et `rollout undo` revient en arrière en secondes.

Padel365 se répare et monte en charge. Mais elle n'est joignable que par un tunnel, son mot de passe est en clair dans un manifeste, et n'importe quel pod du cluster peut joindre la base. L'Atelier 07 l'**expose** proprement, **externalise** sa configuration et **isole** sa base.

---

## Critères de Validation (Checklist)

- [ ] Vous savez situer sur `k8s-control` les pods `kube-apiserver`, `etcd`, `kube-scheduler` et `kube-controller-manager`.
- [ ] `kubectl get pods -n padel365` a montré `padel365-api`, `padel365-web` et `padel365-db-0` en `Running` et `1/1`.
- [ ] `curl -s localhost:8080/api/version` (avec le tunnel) a renvoyé la version de l'API.
- [ ] Après la suppression de tous les pods de l'API, 3 pods ont été recréés ; vous savez pourquoi un pod reste `Pending` (`Insufficient cpu`).
- [ ] La sonde n'a affiché que des `200` pendant la livraison 1.4.1 ; après la livraison défectueuse, `rollout undo` a rétabli l'image `1.4.1`.
- [ ] API à 0 réplique : le frontend répondait `200` et `/api` `502`.

---

👉 Rendez-vous à l'[Atelier 07 : Exposer, configurer et isoler Padel365](../07-Exposer-Configurer-Isoler/README.md).
