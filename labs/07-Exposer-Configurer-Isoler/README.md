# Atelier 07 : Exposer, configurer et isoler Padel365

### Objectifs Pédagogiques :
* **Distinguer** les types de Service (ClusterIP, NodePort) et **utiliser** le DNS interne du cluster.
* **Exposer** Padel365 sous un nom de domaine avec la **Gateway API** (GatewayClass, Gateway, HTTPRoute), successeur de l'Ingress.
* **Externaliser** la configuration dans un **ConfigMap** et **mesurer** ce que vaut réellement un **Secret**.
* **Isoler** la base de données par une **NetworkPolicy**, et **situer** ce que Cilium apporte au réseau du cluster.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Atelier 06 (parties 1 et 2) :** pas obligatoire. Si Padel365 ne tourne pas dans le namespace `padel365`, `atelier 07` le déploie (étape 0).
* **Réseau des pods :** Calico, qui **applique** les NetworkPolicies (tous les plugins réseau ne le font pas).
* **Navigateur :** les NodePorts `30000-32767` du cluster sont ouverts sur Internet (sinon, [Annexe de l'Atelier 00](../00-Installation-Cluster-CloudShell/README.md#annexe-ouvrir-une-application-du-cluster-dans-votre-navigateur)).
* Deux terminaux `bootstrap`, comme à l'Atelier 06.
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

Padel365 se répare toute seule, mais ses joueurs ne la voient pas : elle n'est joignable que par un tunnel `kubectl`. Avant le passage à la télévision, l'équipe doit :

* la publier sous une **adresse lisible** : `padel365.<votre-ip>.sslip.io` ;
* pouvoir changer un réglage **sans reconstruire l'image** (facteur III des 12 facteurs : la configuration vient de l'environnement) ;
* empêcher qu'un pod quelconque du cluster, compromis ou mal configuré, **joigne la base de données**.

```text
Navigateur ──► :30080 (NodePort) ──► Traefik ──► Gateway « padel365 » ──► HTTPRoute
                                                                         ├─ /api ──► Service padel365-api ──► pods API ──┐
                                                                         └─ /    ──► Service padel365-web ──► pods web   │
                                                     NetworkPolicy : seule l'API entre ──► padel365-db ◄────────────────┘
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses.
* Les fichiers à compléter contiennent des `???` : remplacez-les avec `micro` (`Ctrl+S` pour enregistrer, `Ctrl+Q` pour quitter).
* **Toutes les commandes sont données** : copiez-les dans le terminal (`Ctrl+Maj+V` pour coller).
* Chaque fichier à compléter a sa **réponse** dans un encadré replié : ouvrez-le si vous bloquez plus de 2 minutes.
* Pour repartir de zéro à tout moment, ouvrez l'encadré « Repartez de zéro » de l'étape 0.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** préparez l'atelier : Padel365 doit tourner, et votre application reçoit un nom de domaine construit à partir de l'adresse publique de `k8s-control`.

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare le terminal pour cet atelier (Padel365 1.4.1 déployé si besoin : 3 minutes)
atelier 07
# Les pods de Padel365 : trois Running
kubectl get pods
# Le nom de domaine de votre application (sslip.io renvoie l'adresse écrite dans le nom)
echo $HOTE
# Crée le dossier de travail de l'atelier
mkdir -p ~/atelier07
# Se place dans ce dossier
cd ~/atelier07
```

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 07</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Elle place le dépôt sur la branche de départ `main`, à jour.
4. Si Padel365 ne tourne pas déjà (Atelier 06 non fait), elle le déploie en version 1.4.1 dans le namespace `padel365` : elle vous demande alors votre identifiant GitLab et votre jeton, pour l'accès au registre.
5. Elle calcule votre nom de domaine `padel365.<ip-de-k8s-control>.sslip.io` et le range dans la variable `HOTE`.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`, dossier `~`**

```bash
# Supprime le namespace et tout ce qu'il contient
kubectl delete namespace padel365
# Redéploie Padel365 1.4.1
atelier 07
```

</details>

---

## Exercice 1 : Services et DNS interne

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un Service **ClusterIP** donne un nom DNS et une adresse stables, joignables **seulement depuis le cluster**.
* Un Service **NodePort** ouvre en plus le même port sur **tous** les nœuds.

</div>

### Étape 1 : Le DNS du cluster

**À faire :** depuis un pod jetable, résolvez le nom court, puis le nom complet du Service de l'API.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Services du namespace : type, adresse du cluster, ports
kubectl get svc
# Résolution DNS depuis un pod jetable
kubectl run dns --rm -it --restart=Never --image=busybox:1.36 -- nslookup padel365-api
kubectl run dns --rm -it --restart=Never --image=busybox:1.36 -- nslookup padel365-api.padel365.svc.cluster.local
```

### Étape 2 : Passer le frontend en NodePort

**À faire :** changez le type du Service `padel365-web` en `NodePort`, sur le port `30088`, puis ouvrez dans votre navigateur l'adresse affichée par la dernière commande.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Applique la modification fournie (type NodePort, port 30088 ouvert sur les nœuds)
kubectl patch svc padel365-web --patch-file ~/labs/07-Exposer-Configurer-Isoler/fichiers/web-nodeport.yaml
# Colonne TYPE : NodePort ; colonne PORT(S) : 80:30088
kubectl get svc padel365-web
# L'adresse à ouvrir dans votre navigateur
echo http://$HOTE:30088
```

![Padel365 ouverte dans le navigateur sur le NodePort 30088 d'un nœud du cluster](img/atelier07-navigateur-nodeport.png)

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Que signifient les quatre parties du nom `padel365-api.padel365.svc.cluster.local` ? Pourquoi le nom court suffit-il au frontend ?
2. Aucun pod web ne tourne sur `k8s-control` : pourquoi l'adresse de `k8s-control` répond-elle quand même sur `30088` ? Quel composant fait ce travail ?
3. Citez deux défauts du NodePort pour publier un site auprès du public.

</div>

<details class="tip" markdown>
<summary><strong>Indice : questions 2 et 3</strong></summary>

* Question 2 : sur **chaque** nœud tourne un composant réseau de Kubernetes dont le nom contient « proxy » (`kubectl get pods -n kube-system`) ; il renvoie le port vers un pod, où qu'il soit.
* Question 3 : regardez l'adresse que vous avez ouverte : un numéro de port étrange, l'adresse d'**un** nœud (et s'il tombe ?), pas de HTTPS.

</details>

---

## Exercice 2 : Publier sous un nom avec la Gateway API

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* La **Gateway API** sépare les rôles : l'équipe plateforme installe le contrôleur (**GatewayClass**) et ouvre une entrée (**Gateway**), l'équipe applicative écrit ses règles (**HTTPRoute**).
* Un seul point d'entrée sert plusieurs applications, **aiguillées par nom de domaine et par chemin**.

</div>

### Étape 1 : Installer le contrôleur (rôle plateforme)

Kubernetes ne contient que l'**API** de la Gateway : il faut installer ses définitions (CRD), puis un contrôleur qui l'implémente. Ici **Traefik**, installé avec Helm (étudié à l'Atelier 08), et exposé sur le NodePort `30080`.

**À faire :** lisez les réglages fournis, installez les CRD de la Gateway API, puis Traefik avec ces réglages.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Les réglages de Traefik : Gateway API activée, GatewayClass « traefik », NodePort 30080
cat ~/labs/07-Exposer-Configurer-Isoler/fichiers/traefik-valeurs.yaml
# Définitions (CRD) standard de la Gateway API
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.1/standard-install.yaml
# Traefik, installé avec Helm depuis son registre, avec le fichier de réglages
# (une seule commande sur 3 lignes, une minute environ)
helm upgrade --install traefik oci://ghcr.io/traefik/helm/traefik --version 39.0.9 \
  -n traefik --create-namespace --wait \
  -f ~/labs/07-Exposer-Configurer-Isoler/fichiers/traefik-valeurs.yaml
# La GatewayClass doit être acceptée (ACCEPTED True)
kubectl get gatewayclass
```

### Étape 2 : Écrire la Gateway et la route (rôle applicatif)

**À faire :** copiez le squelette fourni, puis remplacez les `???` à l'aide du tableau.

| `???` | Valeur | Où la trouver |
|---|---|---|
| `gatewayClassName` | `traefik` | `kubectl get gatewayclass` |
| `port` | `8000` | port d'écoute **interne** de Traefik (`30080` est le port ouvert sur les nœuds) |
| `hostname` et `hostnames` | votre nom de domaine | `echo $HOTE` (deux fois) |
| chemin `/api` | `padel365-api`, port `80` | `kubectl get svc` |
| chemin `/` | `padel365-web`, port `80` | `kubectl get svc` |

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Votre nom de domaine, à recopier dans le fichier
echo $HOTE
# Copie le squelette de la Gateway et de la route
cp ~/labs/07-Exposer-Configurer-Isoler/fichiers/gateway.yaml .
# Complète les ???
micro gateway.yaml
```

<details class="success" markdown>
<summary><strong>Réponse : gateway.yaml complété</strong> (votre nom de domaine à la place de padel365.1-2-3-4.sslip.io)</summary>

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: padel365
spec:
  gatewayClassName: traefik
  listeners:
    - name: http
      protocol: HTTP
      port: 8000
      hostname: padel365.1-2-3-4.sslip.io
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: padel365
spec:
  parentRefs:
    - name: padel365
  hostnames: [padel365.1-2-3-4.sslip.io]
  rules:
    - matches: [{ path: { type: PathPrefix, value: /api } }]
      backendRefs: [{ name: padel365-api, port: 80 }]
    - matches: [{ path: { type: PathPrefix, value: / } }]
      backendRefs: [{ name: padel365-web, port: 80 }]
```

</details>

**À faire :** appliquez le fichier, vérifiez l'état de la Gateway et de la route, puis ouvrez `http://<HOTE>:30080` dans votre navigateur.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Envoie la Gateway et la route au cluster
kubectl apply -f gateway.yaml
# PROGRAMMED True pour la Gateway ; la route doit être acceptée par la Gateway
kubectl get gateway,httproute
# En bas, Conditions : Accepted et ResolvedRefs doivent valoir True
kubectl describe httproute padel365
# Test par le nom de domaine
curl -s http://$HOTE:30080/api/version
# L'adresse à ouvrir dans votre navigateur
echo http://$HOTE:30080
```

![Padel365 publiée par la Gateway API sous son nom de domaine padel365.<IP>.sslip.io, port 30080 de Traefik](img/atelier07-navigateur-gateway.png)

<details class="tip" markdown>
<summary><strong>Indice : la Gateway ou la route ne passe pas</strong></summary>

* `kubectl describe gateway padel365` : la fin (*Conditions*, *Events*) donne la raison. Un port différent de `8000` ne correspond à aucun point d'entrée de Traefik.
* La route vise des **Services** et leur **port de Service** (`kubectl get svc`), pas les pods ni le port des conteneurs.
* Un `404` de Traefik : le nom de domaine demandé ne correspond pas à `hostname` / `hostnames` (`echo $HOTE`).
* `no available server` : la Gateway et la route sont bonnes, mais le Service n'a aucun pod prêt (`kubectl get pods`, `kubectl get endpoints`).

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Qui, dans une entreprise, écrit la GatewayClass ? la Gateway ? l'HTTPRoute ? Pourquoi les séparer ?
2. L'Ingress (diapositive du cours) fait le même aiguillage par nom et par chemin. Que ne sait-il pas exprimer sans annotations propres à chaque contrôleur ?
3. Pour publier `classement.padel365.<IP>.sslip.io` vers un autre Service, faut-il une seconde Gateway, ou une HTTPRoute de plus ? La Gateway actuelle peut-elle rester telle quelle (regardez son `hostname`) ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : questions 1 à 3</strong></summary>

* Question 1 : relisez le cadre « Ce que vous allez comprendre » : deux équipes, plateforme et applicative.
* Question 2 : avec l'Ingress, les réglages avancés (réécriture, en-têtes, partage du trafic entre deux versions) passent par des annotations différentes pour chaque contrôleur ; la Gateway API les décrit dans ses propres champs.
* Question 3 : `kubectl get gateway -o yaml | grep hostname` : la Gateway n'accepte que les noms qui correspondent à ce champ.

</details>

---

## Exercice 3 : ConfigMap et Secret

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un **ConfigMap** injecte la configuration dans le conteneur : la **même image** sert dans tous les environnements.
* Un **Secret** n'est **pas chiffré** : il est encodé en base64 ; sa protection vient des droits d'accès (RBAC) et du chiffrement d'etcd.

</div>

### Étape 1 : Régler l'API sans reconstruire l'image

**Le besoin :** en recette, l'équipe veut vérifier que le site reste utilisable quand le classement est lent, comme un samedi soir chargé. Elle veut donc ralentir l'API **pour ce seul environnement**, sans fabriquer une image spéciale : la même image doit servir en recette et en production.

L'API prévoit ce réglage : `PADEL365_DEMO_LATENCECLASSEMENTMS`, une attente en millisecondes ajoutée au calcul du classement. Vous allez le lui donner par un **ConfigMap**.

La commande `mesure` (préparée par `atelier 07`) appelle le classement par le nom de domaine et affiche son temps de réponse en secondes.

**À faire :** mesurez le temps de réponse du classement, créez le ConfigMap `padel365-api-config` avec une latence de `2000`, injectez-le dans l'API, puis mesurez de nouveau.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Temps de réponse actuel du classement
mesure
# ConfigMap : une clé, une valeur
kubectl create configmap padel365-api-config --from-literal=PADEL365_DEMO_LATENCECLASSEMENTMS=2000
# Ajoute toutes les clés du ConfigMap aux variables d'environnement du conteneur de l'API
kubectl set env deploy/padel365-api --from=configmap/padel365-api-config
kubectl rollout status deploy/padel365-api
# Laisse 15 secondes à la passerelle pour envoyer les requêtes au nouveau pod
sleep 15
```

**À faire :** mesurez de nouveau le temps de réponse, **trois fois de suite** : rappelez la commande avec la flèche `↑`, puis `Entrée`. Juste après un redémarrage, l'API est lente quelques secondes : retenez la **dernière** mesure. Faites de même après chaque redémarrage. Une mesure de 30 secondes veut dire que la passerelle visait encore l'ancien pod : relancez-la.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Une mesure : relancez-la trois fois (↑ puis Entrée), retenez la dernière
mesure
```

### Étape 2 : Modifier le ConfigMap

**À faire :** passez la latence à `500` dans le ConfigMap, puis mesurez tout de suite, **sans redémarrer**.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Ouvre le ConfigMap dans micro : remplacez 2000 par 500, puis Ctrl+S et Ctrl+Q
kubectl edit configmap padel365-api-config
# Mesure sans redémarrer (trois fois, ↑ puis Entrée)
mesure
```

**À faire :** redémarrez l'API, attendez la fin du redémarrage, et mesurez encore.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Redémarre progressivement les pods de l'API
kubectl rollout restart deploy/padel365-api
# Attend la fin du redémarrage, puis 15 secondes pour la passerelle
kubectl rollout status deploy/padel365-api
sleep 15
# Mesure après redémarrage (trois fois, ↑ puis Entrée)
mesure
```

<details class="tip" markdown>
<summary><strong>Indice : voir la valeur vue par un pod</strong></summary>

`kubectl exec deploy/padel365-api -- printenv PADEL365_DEMO_LATENCECLASSEMENTMS`

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Juste après la modification du ConfigMap, la latence a-t-elle changé ? Pourquoi fallait-il redémarrer les pods ?
2. Quel facteur des 12 facteurs (module 1) cet exercice applique-t-il ? Qu'auriez-vous fait sans ConfigMap ?

</div>

**À faire :** remettez la latence à `0`, puis redémarrez l'API.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Ouvre le ConfigMap dans micro : remplacez 500 par 0, puis Ctrl+S et Ctrl+Q
kubectl edit configmap padel365-api-config
# Redémarre l'API et attend la fin du redémarrage
kubectl rollout restart deploy/padel365-api
kubectl rollout status deploy/padel365-api
```

### Étape 3 : Ce que vaut un Secret

**À faire :** affichez le Secret de la base, copiez la valeur du champ `password`, puis décodez-la.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Le Secret tel que le stocke le cluster
kubectl get secret padel365-db -o yaml
# Décode le mot de passe (remplacez <valeur> par la valeur copiée)
echo <valeur> | base64 -d
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Fallait-il une clé pour lire le mot de passe ? Qu'est-ce qui empêche réellement un développeur de le lire ?
2. Le fichier `k8s/postgres.yaml` contient ce mot de passe en clair, dans Git. Citez deux façons de ne plus versionner de secret.

</div>

---

## Exercice 4 : Isoler la base avec une NetworkPolicy

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Par défaut, **tout pod joint tout pod** du cluster, quel que soit son namespace.
* Une **NetworkPolicy** choisit des pods par étiquette et n'accepte plus que le trafic qu'elle autorise.

</div>

### Étape 1 : Un intrus joint la base

**À faire :** lancez un pod « intrus » et testez s'il joint la base de données.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Un pod quelconque teste la base (accepting connections = joignable)
kubectl run intrus --rm -it --restart=Never --image=postgres:17-alpine -- pg_isready -h padel365-db -t 3
```

### Étape 2 : Écrire la règle

**À faire :** copiez le squelette de la NetworkPolicy, remplacez les `???` (les pods protégés, les pods autorisés, le port de PostgreSQL), puis appliquez-la.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Copie le squelette : seuls les pods de l'API entrent dans les pods de la base
cp ~/labs/07-Exposer-Configurer-Isoler/fichiers/netpol-db.yaml .
# Complète les ???
micro netpol-db.yaml
# Envoie la règle au cluster
kubectl apply -f netpol-db.yaml
```

| `???` | Valeur | Où la trouver |
|---|---|---|
| pods protégés | `padel365-db` | `kubectl get pods --show-labels` (colonne `LABELS`, `app=…`) |
| pods autorisés | `padel365-api` | même commande |
| port | `5432` | `kubectl get svc padel365-db` (colonne `PORT(S)`) |

<details class="success" markdown>
<summary><strong>Réponse : netpol-db.yaml complété</strong></summary>

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: db-acces-api-seulement
spec:
  podSelector:
    matchLabels: { app: padel365-db }
  policyTypes: [Ingress]
  ingress:
    - from:
        - podSelector:
            matchLabels: { app: padel365-api }
      ports:
        - { protocol: TCP, port: 5432 }
```

</details>

**À faire :** relancez l'intrus, puis vérifiez que l'API lit toujours la base.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# L'intrus ne doit plus joindre la base : réponse attendue « no response »
kubectl run intrus --rm -it --restart=Never --image=postgres:17-alpine -- pg_isready -h padel365-db -t 3
# L'API lit toujours la base : le classement s'affiche
curl -s http://$HOTE:30080/api/classement
```

### Étape 3 : Usurper l'étiquette

**À faire :** relancez l'intrus, cette fois en lui donnant l'étiquette de l'API.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Le même intrus, avec l'étiquette de l'API
kubectl run intrus -l app=padel365-api --rm -it --restart=Never --image=postgres:17-alpine -- pg_isready -h padel365-db -t 3
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi l'intrus étiqueté passe-t-il ? Qu'est-ce qui doit donc empêcher n'importe qui de créer des pods dans ce namespace ?
2. Pourquoi une politique « tout refuser par défaut », puis des autorisations au cas par cas, est-elle préférable ?
3. Ici, c'est **Calico** qui applique ces règles. **Cilium** fait de même avec eBPF, filtre aussi selon les URL HTTP et montre les flux (Hubble). À quel besoin de l'équipe sécurité cela répond-il ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : questions 1 et 3</strong></summary>

* Question 1 : la règle autorise un pod d'après ses **étiquettes**, que n'importe qui peut poser ; ce sont les droits d'accès (RBAC, vus avec les Secrets à l'exercice 3) qui décident qui peut créer des pods.
* Question 3 : pensez à ce qu'une règle par adresse et par port ne voit pas : quelle URL est appelée, et qui parle à qui en ce moment.

</details>

**À faire :** libérez le cluster pour les ateliers suivants : supprimez le namespace `padel365`, puis revenez au namespace `default`. Traefik peut rester installé.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Supprime Padel365 et tous ses objets (Gateway, route, ConfigMap, NetworkPolicy...)
kubectl delete namespace padel365
# Le namespace par défaut de kubectl ne doit plus viser un namespace supprimé
kubectl config set-context --current --namespace=default
```

---

## À retenir

* Un **Service** donne un nom DNS stable (`<service>.<namespace>.svc.cluster.local`) ; **NodePort** l'ouvre sur tous les nœuds, ce qui suffit pour tester, pas pour publier.
* La **Gateway API** publie par nom et par chemin, avec des rôles séparés : GatewayClass (contrôleur), Gateway (entrée), HTTPRoute (règles de l'application). Elle succède à l'Ingress.
* Le **ConfigMap** sort la configuration de l'image ; un changement n'atteint les pods qu'à leur redémarrage (pour les variables d'environnement).
* Un **Secret** est encodé, **pas chiffré** : le protéger, c'est restreindre son accès (RBAC), chiffrer etcd et ne jamais le versionner en clair.
* La **NetworkPolicy** filtre par **étiquette** : elle ne vaut que si la création de pods est elle-même contrôlée.

Padel365 est publiée, configurable et isolée : mais au prix de trois fichiers de manifestes, d'un `sed`, de quatre `patch` et d'autant de commandes à rejouer pour chaque environnement. L'Atelier 08 ajoute les **composants complémentaires** du programme : un **chart Helm**, installable en une commande en `dev` comme en `prod`, et un conteneur **sidecar**.

---

## Critères de Validation (Checklist)

- [ ] `nslookup padel365-api` a résolu le nom depuis un pod, et le frontend a répondu sur le NodePort `30088`.
- [ ] `kubectl get gatewayclass` affiche `traefik` accepté, et `http://<HOTE>:30080` affiche Padel365 dans le navigateur.
- [ ] Le temps de réponse du classement a suivi la valeur du ConfigMap (environ 2 s, puis moins d'1 s après redémarrage).
- [ ] Vous avez décodé le mot de passe du Secret, et savez expliquer pourquoi base64 ne protège rien.
- [ ] Après la NetworkPolicy, l'intrus reçoit `no response` alors que l'API lit toujours la base.

---

👉 Rendez-vous à l'[Atelier 08 : Composants complémentaires, Helm et sidecar](../08-Helm-Packager/README.md).
