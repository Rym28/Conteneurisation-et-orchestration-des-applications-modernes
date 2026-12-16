# Atelier 06, partie 2 : Kubernetes livre sans coupure, puis découpe

### Objectifs Pédagogiques :
* **Livrer** une nouvelle version sans coupure, **subir** une livraison défectueuse et **revenir en arrière** en une commande.
* **Évaluer** ce qu'apporte et ce que coûte le découpage d'une application en services : panne isolée, livraison et mise à l'échelle indépendantes.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **[Partie 1](../1-Deployer-Reparer/README.md) :** pas obligatoire. Si Padel365 ne tourne pas dans le namespace `padel365`, `atelier 06-2` la déploie en version `1.4.0` (étape 0).
* **Environnement :** celui de l'[Atelier 00](../../00-Installation-Cluster-CloudShell/README.md) : `ssh bootstrap`, cluster `k8s-control`, `k8s-worker-1`, `k8s-worker-2` à l'état `Ready`.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab (portée `read_registry`).
* **Images :** `api` et `web` en versions `1.4.0` et `1.4.1`, publiées par le formateur dans le registre de l'usine.
* Vous aurez besoin de **deux** terminaux `bootstrap` (deux onglets CloudShell, `ssh bootstrap` dans chacun).
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

Padel365 tourne dans Kubernetes, se répare seule et monte en charge. Samedi, elle passe à la télévision ; vendredi soir, l'équipe doit encore livrer la version `1.4.1` de l'API. Hors de question de couper le service, ni de rester bloqué si la livraison échoue.

Le Deployment sait remplacer ses pods **progressivement**, et garder de quoi **revenir en arrière** en une commande. Et parce que Padel365 est découpée en composants (frontend, API, base), chacun peut tomber, se livrer et grandir **de son côté** : voyons ce que cela change vraiment.

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses.
* **Toutes les commandes sont données** : copiez-les dans le terminal (`Ctrl+Maj+V` pour coller). `kubectl <commande> --help` donne toujours des exemples.
* Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, vérifiez le cluster et préparez l'atelier.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Les trois nœuds doivent être Ready (sinon : relancez le cluster, « Reprendre le travail » de l'Atelier 00)
kubectl get nodes
# Prépare le terminal pour cet atelier (Padel365 déployée en 1.4.0 si besoin)
atelier 06-2
# Les trois composants de Padel365 et leur image
kubectl get deploy,statefulset -o wide
```

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 06-2</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait la partie 1.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver), et place le dépôt sur `main`, à jour.
3. Si Padel365 tourne déjà dans le namespace `padel365` (fin de la partie 1, ou essai précédent), elle la remet dans l'état de départ, en quelques secondes : API en `1.4.0` à 2 répliques, frontend à 1, plus de sonde. Sinon, elle la déploie en version `1.4.0` : elle vous demande votre identifiant GitLab et votre jeton, pour que le cluster puisse télécharger les images.
4. Elle arrête aussi un ancien tunnel `kubectl port-forward` et Padel365 lancée par Compose (Atelier 04), pour libérer le port 8080 du navigateur.

Elle vous laisse dans `~/padel365`, avec `padel365` comme namespace par défaut de `kubectl`.

</details>

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Remet Padel365 dans l'état de départ de l'atelier (API 1.4.0, 2 répliques)
atelier 06-2
```

</details>

---

## Exercice 1 : Livrer sans coupure, puis revenir en arrière

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un Deployment met à jour **progressivement** (*rolling update*) : un nouveau pod doit être **prêt** avant qu'un ancien soit arrêté.
* Chaque mise à jour crée une **révision** ; `rollout undo` revient à la précédente en quelques secondes.

</div>

### Étape 1 : Une sonde qui appelle l'API sans arrêt

**À faire :** ouvrez un second terminal `bootstrap` (un nouvel onglet CloudShell, puis `ssh bootstrap`) et lancez-y une sonde : un pod qui appelle l'API par son Service deux fois par seconde et affiche le code HTTP.

**Terminal `bootstrap` (second terminal), dossier `~`**

```bash
# Lance la sonde (laissez-la tourner ; Ctrl+C pour l'arrêter)
sonde
```

Une suite de `200` s'affiche, deux par seconde : `200` veut dire « l'API a répondu ». Un autre nombre (`502`, `000`…) serait une coupure.

<details class="info" markdown>
<summary><strong>Que fait la commande <code>sonde</code> ?</strong></summary>

Elle lance dans le cluster un petit pod jetable (image `curlimages/curl`), qui appelle `http://padel365-api/api/version`, c'est-à-dire l'API **par son Service**, deux fois par seconde, et affiche le code de chaque réponse. `Ctrl+C` arrête la boucle et supprime le pod.

</details>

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

**À faire :** revenez à la révision précédente, puis vérifiez l'image de l'API.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Annule le dernier déploiement : retour à la révision précédente (1.4.1)
kubectl rollout undo deploy/padel365-api
# Attend la fin du retour arrière
kubectl rollout status deploy/padel365-api
# L'image en service : 1.4.1
kubectl describe deploy padel365-api | grep Image
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel statut prend le nouveau pod ? Les anciens pods tournent-ils encore ? La sonde affiche-t-elle des erreurs ?
2. Combien de temps a pris le retour arrière ? Comparez avec le retour arrière d'une application installée à la main sur une VM.

</div>

**À faire :** arrêtez la sonde (`Ctrl+C` dans le second terminal).

---

## Exercice 2 : Découper l'application, ça change quoi ?

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Des composants séparés **tombent**, **montent en charge** et **se livrent** chacun de leur côté : c'est le bénéfice d'une architecture en services.
* En échange, il y a plus d'objets à surveiller, des appels réseau entre services et des équipes à coordonner : c'est son coût.

</div>

### Étape 1 : Une panne isolée

**À faire :** dans le second terminal, ouvrez un tunnel vers le frontend, puis ouvrez Padel365 dans votre navigateur.

**Terminal `bootstrap` (second terminal), dossier `~`**

```bash
# Tunnel : le port 8080 de bootstrap mène au frontend du cluster (laissez-le ouvert)
# --address 0.0.0.0 : accepte les connexions venues de votre navigateur
kubectl port-forward --address 0.0.0.0 -n padel365 svc/padel365-web 8080:80
```

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Adresse publique de bootstrap
curl -s https://checkip.amazonaws.com
```

Dans votre navigateur, ouvrez `http://<cette adresse>:8080` : le classement s'affiche. Le port 8080 de `bootstrap` est déjà ouvert, vous n'avez rien à faire sur AWS.

**À faire :** arrêtez **toute** l'API (0 réplique), puis rechargez la page.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Arrête toutes les répliques de l'API
kubectl scale deploy/padel365-api --replicas=0
```

Attendez une dizaine de secondes, puis rechargez la page (`F5`) : le frontend s'affiche toujours, mais sans données, avec « Erreur 502 » et « API injoignable ».

![Le navigateur pendant la panne de l'API : le frontend Padel365 s'affiche, avec « Erreur 502 » et « API injoignable »](img/atelier06-panne-api.png)

<details class="tip" markdown>
<summary><strong>La page ne s'ouvre pas dans votre navigateur ?</strong></summary>

Le réseau de votre entreprise bloque peut-être le port 8080. Faites la même vérification depuis `bootstrap` :

```bash
# -I : n'affiche que l'en-tête de la réponse ; la première ligne donne le code
curl -I localhost:8080/
curl -I localhost:8080/api/version
```

Le frontend répond `HTTP/1.1 200 OK`, l'API à travers lui `HTTP/1.1 502 Bad Gateway`.

</details>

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
2. L'API tourne en 1.4.1 et le frontend en 1.4.0 : le site fonctionne-t-il quand même ?
3. Vous avez fait grandir l'API sans toucher au frontend. Était-ce possible avec le bloc unique de la VM ?

</div>

**À faire :** arrêtez le tunnel (`Ctrl+C`). Gardez le namespace `padel365` : l'Atelier 07 en repart.

---

## À retenir

* Le **rolling update** livre sans coupure ; une livraison défectueuse ne casse pas le service, et `rollout undo` revient en arrière en secondes.
* **Découper** en services isole les pannes et permet de livrer et de dimensionner chaque composant séparément ; le prix : plus d'objets, d'appels réseau et de coordination entre équipes.

Padel365 se répare, monte en charge et se livre sans coupure. Mais elle n'est joignable que par un tunnel, son mot de passe est en clair dans un manifeste, et n'importe quel pod du cluster peut joindre la base. L'Atelier 07 l'**expose** proprement, **externalise** sa configuration et **isole** sa base.

---

## Critères de Validation (Checklist)

- [ ] La sonde n'a affiché que des `200` pendant la livraison 1.4.1 ; après la livraison défectueuse, `rollout undo` a rétabli l'image `1.4.1`.
- [ ] API à 0 réplique : le frontend répondait `200` et `/api` `502`.
- [ ] L'API est repartie avec 3 répliques, le frontend avec 1.

---

👉 Rendez-vous à l'[Atelier 07 : Exposer, configurer et isoler Padel365](../../07-Exposer-Configurer-Isoler/README.md).
