# Atelier 07bis : Exposer, configurer et isoler Padel365 (version 30 min)

### Objectifs Pédagogiques :
* **Utiliser** le nom DNS d'un Service, puis **publier** Padel365 sous un nom de domaine avec la **Gateway API**.
* **Changer** un réglage de l'API par un **ConfigMap**, sans reconstruire l'image, et **constater** qu'un **Secret** n'est pas chiffré.
* **Isoler** la base de données par une **NetworkPolicy**.

**Durée : 30 minutes** · Étape 0 (3 min) · Exercice 1 (3 min) · Exercice 2 (10 min) · Exercice 3 (8 min) · Exercice 4 (6 min)

Mêmes objectifs que l'[Atelier 07](07-exposer-configurer-isoler.md), en plus court : faites l'un **ou** l'autre, selon la consigne du formateur.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Atelier 06 :** pas obligatoire. Si Padel365 ne tourne pas, `atelier 07` la déploie (étape 0, 3 minutes).
* **Navigateur :** les ports `30000-32767` du cluster sont ouverts sur Internet.
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer.

</div>

```text
Navigateur ──► :30080 ──► Traefik ──► Gateway ──► HTTPRoute ── /api ──► Service padel365-api ──► pods API ──┐
                                                             └─ /    ──► Service padel365-web ──► pods web  │
                                       NetworkPolicy : seule l'API entre ──► padel365-db ◄──────────────────┘
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* **Une étape = un bloc** : copiez tout le bloc dans le terminal (`Ctrl+Maj+V` pour coller), puis lisez le résultat attendu juste en dessous.
* Une seule question par exercice ; la réponse est repliée juste après.
* Pour repartir de zéro à tout moment : relancez `atelier 07`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap` (3 min)

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare l'atelier (Padel365 déployée si besoin : 3 minutes)
atelier 07
# Les pods de Padel365 : trois Running
kubectl get pods
# Votre nom de domaine (sslip.io renvoie l'adresse écrite dans le nom)
echo $HOTE
# Le dossier de travail de l'atelier
mkdir -p ~/atelier07 && cd ~/atelier07
```

---

## Exercice 1 : Le nom d'un Service (3 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un **Service** donne aux pods un **nom** stable, joignable depuis tout le cluster : `padel365-api`. Les pods changent, le nom reste.

</div>

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Les Services de Padel365 : nom, type, port
kubectl get svc
# Depuis un pod jetable, traduit le nom du Service en adresse
kubectl run dns --rm -it --restart=Never --image=busybox:1.36 -- nslookup padel365-api
```

**Résultat attendu :** `Name: padel365-api.padel365.svc.cluster.local` et une `Address` : le DNS du cluster a trouvé le Service.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Le frontend joint l'API par le nom `padel365-api`, jamais par l'adresse d'un pod. Pourquoi ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Les pods sont jetables : à chaque redémarrage, leur adresse change. Le nom du Service, lui, ne change pas, et le Service envoie les requêtes vers les pods en marche.

</details>

---

## Exercice 2 : Publier sous un nom avec la Gateway API (10 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* La **Gateway API** publie une application **sous un nom de domaine**, et aiguille **par chemin** : `/api` vers l'API, le reste vers le frontend.
* Deux rôles : l'équipe plateforme installe le contrôleur et ouvre l'entrée (**Gateway**) ; l'équipe applicative écrit ses règles (**HTTPRoute**).

</div>

### Étape 1 : Installer le contrôleur (rôle plateforme)

Kubernetes ne contient que l'**API** de la Gateway : on installe ses définitions, puis un contrôleur qui la fait fonctionner, ici **Traefik**, ouvert sur le port `30080` des nœuds.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Définitions standard de la Gateway API
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.1/standard-install.yaml
# Traefik, installé avec Helm (une seule commande sur 3 lignes, une minute environ)
helm upgrade --install traefik oci://ghcr.io/traefik/helm/traefik --version 39.0.9 \
  -n traefik --create-namespace --wait \
  -f ~/labs/07-Exposer-Configurer-Isoler/fichiers/traefik-valeurs.yaml
# Le contrôleur est prêt : ACCEPTED True
kubectl get gatewayclass
```

### Étape 2 : Écrire la Gateway et la route (rôle applicatif)

**À faire :** copiez tout le bloc : il crée `gateway.yaml` avec **votre** nom de domaine. Puis remplacez les **deux** `???` dans `micro` : le **Service** vers lequel envoyer chaque chemin (voir `kubectl get svc`, exercice 1).

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Crée gateway.yaml ($HOTE est remplacé par votre nom de domaine) ; tout le bloc, jusqu'à FIN
cat > gateway.yaml <<FIN
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway                     # l'entrée : Traefik écoute ce nom de domaine
metadata:
  name: padel365
spec:
  gatewayClassName: traefik       # le contrôleur installé à l'étape 1
  listeners:
    - name: http
      protocol: HTTP
      port: 8000                  # port interne de Traefik (30080 est celui des nœuds)
      hostname: $HOTE
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute                   # les règles de l'application
metadata:
  name: padel365
spec:
  parentRefs:
    - name: padel365              # rattachée à la Gateway ci-dessus
  hostnames: [$HOTE]
  rules:
    - matches: [{ path: { type: PathPrefix, value: /api } }]
      backendRefs: [{ name: ???, port: 80 }]    # ① le Service de l'API
    - matches: [{ path: { type: PathPrefix, value: / } }]
      backendRefs: [{ name: ???, port: 80 }]    # ② le Service du frontend
FIN
# Ouvre le fichier pour remplacer les deux ??? (Ctrl+S pour enregistrer, Ctrl+Q pour quitter)
micro gateway.yaml
```

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

① `padel365-api` ; ② `padel365-web`. Sans éditeur, cette commande remplace les deux `???` :

```bash
# Remplace le 1er ??? par padel365-api, le 2e par padel365-web
sed -i '0,/name: ???/s//name: padel365-api/; 0,/name: ???/s//name: padel365-web/' gateway.yaml
```

</details>

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Envoie la Gateway et la route au cluster, puis attend 10 secondes
kubectl apply -f gateway.yaml
sleep 10
# PROGRAMMED True pour la Gateway, et la route rattachée
kubectl get gateway,httproute
# L'API, par le nom de domaine
curl -s http://$HOTE:30080/api/version
# L'adresse à ouvrir dans votre navigateur
echo http://$HOTE:30080
```

**Résultat attendu :** la version de l'API, puis Padel365 dans votre navigateur, sous son nom de domaine.

![Padel365 publiée par la Gateway API sous son nom de domaine padel365.<IP>.sslip.io, port 30080 de Traefik](img/atelier07-navigateur-gateway.png)

<details class="tip" markdown>
<summary><strong>Indice : ça ne répond pas</strong></summary>

* **`404`** : un `???` reste dans le fichier, ou le nom de domaine ne correspond pas. `grep -n "???\|hostname" gateway.yaml`, corrigez, puis `kubectl apply -f gateway.yaml`.
* **`no available server`** : la route est bonne, mais les pods ne sont pas prêts (`kubectl get pods`) ; attendez.
* Le détail de l'erreur : `kubectl describe httproute padel365`, en bas (*Conditions*).

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans `gateway.yaml`, quelle règle envoie `/api` vers l'API ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

La première règle de l'HTTPRoute : le chemin qui commence par `/api` (`PathPrefix`) part vers le Service `padel365-api`. Tout le reste (`/`) part vers `padel365-web`.

</details>

---

## Exercice 3 : ConfigMap et Secret (8 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un **ConfigMap** donne un réglage au conteneur : la **même image** sert partout, seul le réglage change.
* Un **Secret** n'est **pas chiffré** : il est seulement encodé (base64).

</div>

### Étape 1 : Ralentir l'API par un réglage

L'API prévoit un réglage de démonstration, `PADEL365_DEMO_LATENCECLASSEMENTMS` : une attente, en millisecondes, ajoutée au calcul du classement. La commande `mesure` (préparée par `atelier 07`) affiche le temps de réponse du classement, en secondes.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Temps de réponse actuel : moins d'une seconde
mesure
# Le ConfigMap : une clé, une valeur (2000 ms = 2 secondes)
kubectl create configmap padel365-api-config --from-literal=PADEL365_DEMO_LATENCECLASSEMENTMS=2000
# Donne le ConfigMap à l'API (ses pods redémarrent), attend la fin, puis 15 secondes
kubectl set env deploy/padel365-api --from=configmap/padel365-api-config
kubectl rollout status deploy/padel365-api
sleep 15
# Trois mesures de suite : retenez la dernière
for i in 1 2 3; do mesure; done
```

**Résultat attendu :** la dernière mesure dépasse **2 secondes**. Même image, autre comportement : seul le réglage a changé. (Une mesure de 30 secondes : la passerelle visait encore l'ancien pod ; relancez `mesure`.)

### Étape 2 : Lire un Secret

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Remet la latence à 0, sans rien retaper : on recrée le ConfigMap, puis on redémarre l'API
kubectl create configmap padel365-api-config --from-literal=PADEL365_DEMO_LATENCECLASSEMENTMS=0 --dry-run=client -o yaml | kubectl apply -f -
kubectl rollout restart deploy/padel365-api
# Le mot de passe de la base, tel que le cluster le stocke, puis décodé
kubectl get secret padel365-db -o jsonpath='{.data.password}'; echo
kubectl get secret padel365-db -o jsonpath='{.data.password}' | base64 -d; echo
```

**Résultat attendu :** une suite de caractères illisible, puis le mot de passe **en clair**.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Fallait-il une clé pour lire le mot de passe ? Qu'est-ce qui protège vraiment un Secret ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Non : base64 est un simple encodage, que tout le monde sait défaire. Ce qui protège un Secret, ce sont les **droits d'accès** (qui a le droit de le lire) et le chiffrement de la base du cluster ; et on ne le range jamais en clair dans Git.

</details>

---

## Exercice 4 : Isoler la base (6 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Par défaut, **tout pod joint tout pod** du cluster.
* Une **NetworkPolicy** ne laisse entrer, dans les pods qu'elle protège, que le trafic qu'elle autorise.

</div>

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# 1. Un pod « intrus » teste la base : « accepting connections » = il la joint
kubectl run intrus --rm -it --restart=Never --image=postgres:17-alpine -- pg_isready -h padel365-db -t 3
# 2. La règle : dans les pods de la base, seuls les pods de l'API entrent, sur le port 5432
cat > netpol-db.yaml <<'FIN'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: db-acces-api-seulement
spec:
  podSelector:                          # les pods protégés : la base
    matchLabels: { app: padel365-db }
  policyTypes: [Ingress]                # on filtre ce qui entre
  ingress:
    - from:
        - podSelector:                  # les seuls pods autorisés : l'API
            matchLabels: { app: padel365-api }
      ports:
        - { protocol: TCP, port: 5432 } # le port de PostgreSQL
FIN
kubectl apply -f netpol-db.yaml
# 3. L'intrus de nouveau : « no response » attendu
kubectl run intrus --rm -it --restart=Never --image=postgres:17-alpine -- pg_isready -h padel365-db -t 3
# 4. L'API lit toujours la base : le classement s'affiche
curl -s http://$HOTE:30080/api/classement
```

**Résultat attendu :** l'intrus joint la base avant la règle (`accepting connections`), plus après (`no response`) ; l'API, elle, affiche toujours le classement.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Comment la règle reconnaît-elle les pods de l'API ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Par leur **étiquette** `app: padel365-api`. C'est aussi sa limite : un pod qui porte la même étiquette passerait. Il faut donc aussi contrôler qui a le droit de créer des pods.

</details>

**À faire :** libérez le cluster pour l'atelier suivant. Traefik peut rester installé.

**Terminal `bootstrap`, dossier `~/atelier07`**

```bash
# Supprime Padel365 et tous ses objets (Gateway, route, ConfigMap, NetworkPolicy...)
kubectl delete namespace padel365
# kubectl revient au namespace par défaut
kubectl config set-context --current --namespace=default
```

---

## À retenir

* Un **Service** donne un nom stable aux pods ; la **Gateway API** publie l'application sous un **nom de domaine** et aiguille par chemin.
* Un **ConfigMap** sort le réglage de l'image : la même image sert partout.
* Un **Secret** est encodé, **pas chiffré** : on le protège par les droits d'accès, jamais en clair dans Git.
* Une **NetworkPolicy** filtre le trafic par **étiquette** : seule l'API entre dans la base.

---

## Critères de Validation (Checklist)

- [ ] `nslookup padel365-api` a trouvé le Service depuis un pod.
- [ ] Padel365 s'affichait dans le navigateur à `http://<HOTE>:30080`.
- [ ] La mesure du classement dépassait 2 secondes avec le ConfigMap.
- [ ] Le mot de passe du Secret s'est affiché en clair après `base64 -d`.
- [ ] Après la NetworkPolicy, l'intrus recevait `no response` et l'API lisait toujours la base.

---

👉 Rendez-vous à l'[Atelier 08 : Composants complémentaires, Helm et sidecar](08-helm-packager.md).
