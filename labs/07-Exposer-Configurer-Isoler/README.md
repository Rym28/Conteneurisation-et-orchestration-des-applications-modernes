# Atelier 07 : Exposer, configurer et isoler Padel365

### Objectifs Pédagogiques :
* **Distinguer** les types de Service (ClusterIP, NodePort) et **utiliser** le DNS interne du cluster.
* **Exposer** Padel365 sous un nom de domaine avec la **Gateway API** (GatewayClass, Gateway, HTTPRoute), successeur de l'Ingress.
* **Externaliser** la configuration dans un **ConfigMap** et **mesurer** ce que vaut réellement un **Secret**.
* **Isoler** la base de données par une **NetworkPolicy**, et **situer** ce que Cilium apporte au réseau du cluster.

> Programme MG918 : chapitre 3 « Orchestration » (services, Ingress Controller et load balancer : Gateway API ; gestion de configuration et des secrets : ConfigMap, Secret, Vault ; service discovery ; sécurité réseau) · Objectif « Situer les acteurs majeurs et les usages actuels »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Atelier 06 terminé :** Padel365 tourne dans le namespace `padel365` (`kubectl get pods -n padel365` : trois pods `Running`).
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
* Les fichiers à compléter contiennent des `???` : remplacez-les avec `nano` (`Ctrl+O`, Entrée pour enregistrer, `Ctrl+X` pour quitter).
* Une commande déjà vue n'est plus donnée : retrouvez-la, ou ouvrez l'**indice**.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** vérifiez que Padel365 tourne, puis calculez le nom de domaine de votre application à partir de l'adresse publique de `k8s-control`.

**Terminal `bootstrap`, dossier `~`**

```bash
# Namespace par défaut et pods de Padel365
kubectl config set-context --current --namespace=padel365
kubectl get pods
# Adresse publique de k8s-control, lue dans la configuration de kubectl
IP_CTRL=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' | cut -d/ -f3 | cut -d: -f1)
# Nom de domaine de l'application : sslip.io renvoie l'adresse écrite dans le nom
HOTE="padel365.${IP_CTRL//./-}.sslip.io"
echo "export HOTE=$HOTE" >> ~/.bashrc
# Affiche ce nom
echo $HOTE
# Crée le dossier de travail de l'atelier
mkdir -p ~/atelier07
# Se place dans ce dossier
cd ~/atelier07
```

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (Atelier 06 non terminé ou namespace supprimé)</strong></summary>

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Recrée le namespace, l'accès au registre et Padel365 (version 1.4.1)
kubectl delete namespace padel365 --ignore-not-found --wait=true
kubectl create namespace padel365
kubectl config set-context --current --namespace=padel365
read -rsp "Jeton GitLab : " JETON
kubectl create secret docker-registry gitlab-registry --docker-server=$REGISTRE --docker-username=<prenom> --docker-password="$JETON"
kubectl patch serviceaccount default -p '{"imagePullSecrets": [{"name": "gitlab-registry"}]}'
sed -s -e "1i ---" -e "s#registry.usine.local#$REGISTRE#; s#api:1.4.0#api:1.4.1#" ~/padel365/k8s/*.yaml | kubectl apply -f -
kubectl rollout status deploy/padel365-api --timeout=5m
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
# Change le type du Service et fixe le port ouvert sur les nœuds
kubectl patch svc padel365-web -p '{"spec": {"type": "NodePort", "ports": [{"port": 80, "targetPort": 8080, "nodePort": 30088}]}}'
kubectl get svc padel365-web
# Test depuis bootstrap, par l'adresse de k8s-control
curl -s -o /dev/null -w "%{http_code}\n" http://$IP_CTRL:30088
# L'adresse à ouvrir dans votre navigateur (nouveau terminal : relancez d'abord la ligne IP_CTRL de l'étape 0)
echo "http://$IP_CTRL:30088"
```

![Padel365 ouverte dans le navigateur sur le NodePort 30088 d'un nœud du cluster](img/atelier07-navigateur-nodeport.png)

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Que signifient les quatre parties du nom `padel365-api.padel365.svc.cluster.local` ? Pourquoi le nom court suffit-il au frontend ?
2. Aucun pod web ne tourne sur `k8s-control` : pourquoi l'adresse de `k8s-control` répond-elle quand même sur `30088` ? Quel composant fait ce travail ?
3. Citez deux défauts du NodePort pour publier un site auprès du public.

</div>

---

## Exercice 2 : Publier sous un nom avec la Gateway API

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* La **Gateway API** sépare les rôles : l'équipe plateforme installe le contrôleur (**GatewayClass**) et ouvre une entrée (**Gateway**), l'équipe applicative écrit ses règles (**HTTPRoute**).
* Un seul point d'entrée sert plusieurs applications, **aiguillées par nom de domaine et par chemin**.

</div>

### Étape 1 : Installer le contrôleur (rôle plateforme)

Kubernetes ne contient que l'**API** de la Gateway : il faut installer ses définitions (CRD), puis un contrôleur qui l'implémente. Ici **Traefik**, installé avec Helm (étudié à l'Atelier 08), et exposé sur le NodePort `30080`.

**À faire :** installez les CRD de la Gateway API, puis Traefik.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Définitions (CRD) standard de la Gateway API
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.1/standard-install.yaml
# Ajoute le dépôt du chart Traefik
helm repo add traefik https://traefik.github.io/charts
# Met à jour la liste de ses charts
helm repo update traefik
# Traefik : fournisseur Gateway API activé, GatewayClass « traefik », sans Gateway par défaut, NodePort 30080
helm upgrade --install traefik traefik/traefik --version 39.0.9 -n traefik --create-namespace \
  --set providers.kubernetesGateway.enabled=true --set gatewayClass.name=traefik --set gateway.enabled=false \
  --set service.type=NodePort --set ports.web.nodePort=30080 --wait
# La GatewayClass doit être acceptée (ACCEPTED True)
kubectl get gatewayclass
```

### Étape 2 : Écrire la Gateway et la route (rôle applicatif)

**À faire :** créez le fichier, puis remplacez les `???` : la GatewayClass créée à l'étape 1 (`kubectl get gatewayclass` affiche son nom), le port d'écoute interne de Traefik (`8000`, et non `30080`, qui est le port ouvert sur les nœuds), et les Services et ports visés par chaque chemin.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Crée le squelette ; $HOTE est remplacé par votre nom de domaine à la création
cat > gateway.yaml <<EOF
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: padel365
spec:
  gatewayClassName: ???
  listeners:
    - name: http
      protocol: HTTP
      port: ???
      hostname: $HOTE
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: padel365
spec:
  parentRefs:
    - name: padel365
  hostnames: [$HOTE]
  rules:
    - matches: [{ path: { type: PathPrefix, value: /api } }]
      backendRefs: [{ name: ???, port: ??? }]
    - matches: [{ path: { type: PathPrefix, value: / } }]
      backendRefs: [{ name: ???, port: ??? }]
EOF
# Complète les ???
nano gateway.yaml
```

**À faire :** appliquez le fichier, vérifiez l'état de la Gateway et de la route, puis ouvrez `http://<HOTE>:30080` dans votre navigateur.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Envoie la Gateway et la route au cluster
kubectl apply -f gateway.yaml
# PROGRAMMED True pour la Gateway ; la route doit être acceptée par la Gateway
kubectl get gateway,httproute
kubectl describe httproute padel365 | grep -A3 "Type:"
# Test par le nom de domaine
curl -s http://$HOTE:30080/api/version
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

**À faire :** mesurez le temps de réponse du classement, créez le ConfigMap `padel365-api-config` avec une latence de `2000`, injectez-le dans l'API, puis mesurez de nouveau.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Temps de réponse actuel du classement
curl -s -o /dev/null -w "%{time_total} s\n" http://$HOTE:30080/api/classement
# ConfigMap : une clé, une valeur
kubectl create configmap padel365-api-config --from-literal=PADEL365_DEMO_LATENCECLASSEMENTMS=2000
# Ajoute toutes les clés du ConfigMap aux variables d'environnement du conteneur de l'API
kubectl set env deploy/padel365-api --from=configmap/padel365-api-config
kubectl rollout status deploy/padel365-api
```

**À faire :** mesurez de nouveau le temps de réponse, **cinq fois de suite**. Juste après un redémarrage, l'API est lente quelques secondes : retenez la **dernière** mesure. Faites de même après chaque redémarrage.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Cinq mesures de suite : les premières peuvent être lentes, retenez la dernière
for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{time_total} s\n" http://$HOTE:30080/api/classement; done
```

### Étape 2 : Modifier le ConfigMap

**À faire :** passez la latence à `500` dans le ConfigMap, puis mesurez tout de suite, **sans redémarrer**.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Régénère le ConfigMap et l'applique par-dessus l'existant
kubectl create configmap padel365-api-config --from-literal=PADEL365_DEMO_LATENCECLASSEMENTMS=500 --dry-run=client -o yaml | kubectl apply -f -
# Mesure tout de suite, sans redémarrer l'API
for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{time_total} s\n" http://$HOTE:30080/api/classement; done
```

**À faire :** redémarrez l'API, puis mesurez encore.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Redémarre progressivement les pods de l'API
kubectl rollout restart deploy/padel365-api
# Attend la fin du redémarrage
kubectl rollout status deploy/padel365-api
# Mesure après le redémarrage (retenez la dernière)
for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{time_total} s\n" http://$HOTE:30080/api/classement; done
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

**À faire :** remettez la latence à `0` (ConfigMap, puis redémarrage).

### Étape 3 : Ce que vaut un Secret

**À faire :** affichez le Secret de la base, puis décodez son mot de passe.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Le Secret tel que le stocke le cluster
kubectl get secret padel365-db -o yaml
# Décode le champ password
kubectl get secret padel365-db -o jsonpath='{.data.password}' | base64 -d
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

**À faire :** créez la NetworkPolicy, remplacez les `???` (les pods protégés, les pods autorisés, le port de PostgreSQL), puis appliquez-la.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Squelette : seuls les pods de l'API entrent dans les pods de la base
cat > netpol-db.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: db-acces-api-seulement
spec:
  podSelector:
    matchLabels: { app: ??? }
  policyTypes: [Ingress]
  ingress:
    - from:
        - podSelector:
            matchLabels: { app: ??? }
      ports:
        - { protocol: TCP, port: ??? }
EOF
nano netpol-db.yaml
kubectl apply -f netpol-db.yaml
```

<details class="tip" markdown>
<summary><strong>Indice : où trouver les valeurs</strong></summary>

* Les étiquettes des pods : `kubectl get pods --show-labels` (colonne `LABELS`, `app=…`).
* Le port de la base : `kubectl get svc padel365-db` (colonne `PORT(S)`).

</details>

**À faire :** relancez l'intrus, puis vérifiez que l'API lit toujours la base (classement par le nom de domaine).

<details class="tip" markdown>
<summary><strong>Indice : les deux tests</strong></summary>

La commande `kubectl run intrus …` de l'étape 1 (réponse attendue : `no response`), puis `curl -s http://$HOTE:30080/api/classement | head -c 200`.

</details>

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
