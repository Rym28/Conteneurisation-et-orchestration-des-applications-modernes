# Atelier 09 : CaaS et serverless de conteneurs avec Knative

### Objectifs Pédagogiques :
* **Situer** le CaaS (*Containers as a Service* : Cloud Run, Azure Container Apps, AWS App Runner) entre l'orchestrateur géré et le serverless de fonctions.
* **Déployer** un conteneur en **une commande**, sans écrire de Deployment, de Service ni de route.
* **Observer** la mise à l'échelle **jusqu'à zéro** et mesurer le **démarrage à froid** d'un conteneur nginx et d'une API Java.
* **Répartir** le trafic entre deux **révisions** (livraison progressive 90/10).

> Programme MG918 : chapitre 4 « Service de conteneurisation » (Container as a Service : Cloud Run, Azure Container Apps, Knative ; évolution vers le serverless) · Objectifs « Comprendre les principes fondamentaux de la conteneurisation » et « Situer les acteurs majeurs et les usages actuels »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** `bootstrap`, le cluster et la CLI `kn` installés à l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) (`kn version`).
* **Atelier 08 terminé :** fichier `~/valeurs-formation.yaml`, namespaces `padel365-dev` et `padel365-prod` supprimés.
* **Navigateur :** le NodePort `31080` du cluster (ou [l'Annexe de l'Atelier 00](../00-Installation-Cluster-CloudShell/README.md#annexe-ouvrir-une-application-du-cluster-dans-votre-navigateur)).
* Deux terminaux `bootstrap`.
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

Le club organisateur d'un tournoi veut une **page d'inscription Padel365** pour un seul week-end, puis plus rien pendant des mois. Faire tourner des pods en permanence, payer des nœuds et gérer un cluster pour cela : c'est disproportionné.

Les **plateformes CaaS** du cloud (Google Cloud Run, Azure Container Apps, AWS App Runner) prennent une image et rendent une URL : le fournisseur gère les machines, la mise à l'échelle et facture à la requête. Plusieurs reposent sur **Knative**, le projet open source que vous installez ici sur votre cluster pour voir ce qui se passe sous le capot.

```text
kn service create web --image …/web:1.4.1
        │
        ▼
Knative Service ──► Configuration ──► Révision web-v1 (immuable) ──► Deployment, pods (0 … N)
        └─────────► Route ──► http://web.padel365-caas.<IP>.sslip.io:31080
                                   │
              Kourier (entrée) ──► activator (tient la requête pendant le démarrage à froid)
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses.
* `kn <commande> --help` donne toujours des exemples.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**Terminal `bootstrap`, dossier `~`**

```bash
# Version de la CLI Knative
kn version
# Adresse publique de k8s-control (comme à l'Atelier 07)
IP_CTRL=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' | cut -d/ -f3 | cut -d: -f1)
# Affiche cette adresse
echo $IP_CTRL
# Se place dans le dépôt Padel365
cd ~/padel365
# Revient sur main
git switch main
# Met main à jour
git pull
```

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Supprime le namespace de l'atelier (Knative reste installé)
kubectl delete namespace padel365-caas --wait=true
# Atelier 08 non fait : recrée le fichier de valeurs utilisé à l'exercice 2
cat > ~/valeurs-formation.yaml <<EOF
imagePullSecrets: [{ name: gitlab-registry }]
api:
  image: { repo: $REGISTRE/padel365/padel365/api }
web:
  image: { repo: $REGISTRE/padel365/padel365/web }
EOF
```

Puis reprenez l'exercice 2 (ou l'exercice 1 si Knative n'est pas installé : `kubectl get ns knative-serving`).

</details>

---

## Exercice 1 : Installer la plateforme (le travail du fournisseur)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un CaaS, c'est un orchestrateur **plus** une couche qui cache les objets Kubernetes. Chez un fournisseur cloud, cette étape est invisible : vous ne la payez qu'en usage.

</div>

**À faire :** installez Knative Serving et sa couche réseau Kourier, exposez Kourier sur le NodePort `31080`, puis donnez à Knative le domaine `<IP>.sslip.io`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Définitions (CRD) et cœur de Knative Serving
kubectl apply -f https://github.com/knative/serving/releases/download/knative-v1.16.0/serving-crds.yaml
kubectl apply -f https://github.com/knative/serving/releases/download/knative-v1.16.0/serving-core.yaml
# Couche réseau Kourier, puis Knative l'utilise comme entrée
kubectl apply -f https://github.com/knative/net-kourier/releases/download/knative-v1.16.0/kourier.yaml
kubectl patch configmap/config-network -n knative-serving --type merge -p '{"data": {"ingress-class": "kourier.ingress.networking.knative.dev"}}'
# Kourier joignable sur le port 31080 de chaque nœud
kubectl patch svc kourier -n kourier-system -p '{"spec": {"type": "NodePort", "ports": [{"name": "http2", "port": 80, "targetPort": 8080, "nodePort": 31080}]}}'
# Domaine des URL : <service>.<namespace>.<IP>.sslip.io
kubectl patch configmap/config-domain -n knative-serving --type merge -p "{\"data\": {\"${IP_CTRL}.sslip.io\": \"\"}}"
# Les pods de Knative doivent être Running (1 à 2 minutes)
kubectl get pods -n knative-serving
# Les pods de Kourier aussi
kubectl get pods -n kourier-system
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de composants Knative tournent dans `knative-serving` ? À votre avis, lequel décide du nombre de pods ? lequel retient les requêtes quand il n'y a aucun pod ?
2. Sur Cloud Run ou Azure Container Apps, qui fait cette installation, qui la met à jour, qui paie les nœuds ?

</div>

---

## Exercice 2 : Un conteneur, une commande, une URL

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `kn service create` remplace Deployment, Service, route et autoscaler : vous ne donnez **que l'image** et ses réglages.
* Chaque pod Knative a **deux** conteneurs : l'application et le *sidecar* `queue-proxy` (le motif vu à l'Atelier 08).

</div>

### Étape 1 : La base et l'API, avec le chart

**À faire :** créez le namespace `padel365-caas` et son secret de registre, puis installez le chart **sans** frontend (0 réplique web) : la base et l'API restent des objets Kubernetes classiques.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Namespace par défaut de l'atelier, accès au registre
kubectl create namespace padel365-caas
kubectl config set-context --current --namespace=padel365-caas
read -rsp "Jeton GitLab : " JETON
kubectl create secret docker-registry gitlab-registry --docker-server=$REGISTRE --docker-username=<prenom> --docker-password="$JETON"
# Base et API par le chart de l'Atelier 08, frontend à 0 réplique
helm install padel365 charts/padel365 -f ~/valeurs-formation.yaml --set web.replicas=0 --set web.service.type=ClusterIP --wait --timeout 5m
```

### Étape 2 : Le frontend en Knative

**À faire :** déployez le frontend comme service Knative `web`, puis ouvrez l'URL affichée dans votre navigateur, **en ajoutant `:31080`**.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Image, port du conteneur, adresse de l'API, secret de registre, nom de la révision
kn service create web --image $REGISTRE/padel365/padel365/web:1.4.1 --port 8080 \
  --env API_URL=http://padel365-api --pull-secret gitlab-registry --revision-name v1
# Ce que Knative a créé pour vous
kubectl get ksvc,configuration,revision,route
kubectl get deploy,pods
```

![Padel365 servie par Knative à l'URL web.padel365-caas.<IP>.sslip.io, port 31080 de Kourier](img/atelier09-navigateur-knative.png)

<details class="tip" markdown>
<summary><strong>Indice : le service ne devient pas Ready</strong></summary>

* `kn service describe web` puis `kn revision describe web-v1` : la raison apparaît dans *Conditions*.
* `Unable to fetch image` : Knative lit le registre pour figer l'image par son **digest** ; vérifiez `--pull-secret` et le jeton (`kubectl get secret gitlab-registry`).
* Navigateur sans réponse mais `curl` OK depuis `bootstrap` : NodePort bloqué par votre réseau, voir l'Annexe de l'Atelier 00.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien d'objets Kubernetes Knative a-t-il créés à partir d'une seule commande ? Lesquels auriez-vous écrits à la main à l'Atelier 06 ?
2. Combien de conteneurs dans le pod `web` (`READY`) ? Nommez-les (`kubectl get pod <pod> -o jsonpath='{.spec.containers[*].name}'`).
3. `kubectl get revision web-v1 -o jsonpath='{.status.containerStatuses[0].imageDigest}'` : pourquoi Knative fige-t-il l'image par son digest plutôt que par son tag ?

</div>

---

## Exercice 3 : Jusqu'à zéro, puis le démarrage à froid

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Sans requête, Knative **supprime tous les pods** (environ 1 min 30 par défaut) : on ne paie plus rien.
* La requête suivante subit un **démarrage à froid** : sa durée dépend de l'image et de l'application.

</div>

**À faire :** dans le second terminal, surveillez les pods. N'envoyez plus aucune requête et attendez qu'il n'y ait plus aucun pod `web`.

**Terminal `bootstrap` (second terminal), dossier `~`**

```bash
# Pods du namespace en continu (laisser ouvert)
kubectl get pods -n padel365-caas --watch
```

**À faire :** une fois les pods `web` disparus, mesurez la première requête, puis la suivante.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# URL du service Knative
URL_WEB=$(kn service describe web -o url):31080
# Affiche cette URL
echo $URL_WEB
# Première requête (démarrage à froid), puis seconde (pod chaud)
curl -s -o /dev/null -w "froid : %{time_total} s\n" $URL_WEB/healthz
curl -s -o /dev/null -w "chaud : %{time_total} s\n" $URL_WEB/healthz
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de temps après la dernière requête le pod a-t-il disparu ? Combien a duré le démarrage à froid ?
2. Pendant ce démarrage, la requête a-t-elle échoué ? Quel composant l'a retenue ?
3. Pour quel usage le démarrage à froid est-il acceptable ? Lequel ne le tolère pas ?

</div>

---

## Exercice 4 : Révisions et trafic progressif sur l'API

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Chaque modification d'un service Knative crée une **révision immuable** ; la route répartit le trafic entre révisions, au **pourcentage près**.
* Une API Java démarre bien plus lentement que nginx : on lui garde souvent **un pod chaud** (`--scale-min 1`).

</div>

### Étape 1 : L'API en Knative

**À faire :** déployez l'API comme service Knative `api`, branchée sur la base du chart, avec le commit `rev1`, et mesurez son temps de démarrage.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# API Knative : base du chart, mot de passe lu dans le Secret padel365-db, un pod toujours chaud
time kn service create api --image $REGISTRE/padel365/padel365/api:1.4.1 --port 8080 --pull-secret gitlab-registry \
  --env SPRING_DATASOURCE_URL=jdbc:postgresql://padel365-db:5432/padel365 --env SPRING_DATASOURCE_USERNAME=postgres \
  --env-value-from SPRING_DATASOURCE_PASSWORD=secret:padel365-db:password \
  --env GIT_COMMIT=rev1 --revision-name rev1 --scale-min 1
URL_API=$(kn service describe api -o url):31080
curl -s $URL_API/api/version
```

### Étape 2 : 90 % / 10 %

**À faire :** créez la révision `rev2` (seul le commit change), en ne lui envoyant que 10 % du trafic, puis envoyez 40 requêtes et comptez les réponses de chaque révision.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Nouvelle révision ; la route garde 90 % sur rev1, 10 % sur la dernière révision
kn service update api --env GIT_COMMIT=rev2 --revision-name rev2 --traffic api-rev1=90 --traffic @latest=10
kn revision list
# 40 requêtes, puis décompte par commit
for i in $(seq 40); do curl -s $URL_API/api/version | jq -r .commit; done | sort | uniq -c
```

<details class="tip" markdown>
<summary><strong>Indice : basculer tout le trafic sur rev2, puis revenir</strong></summary>

`kn service update api --traffic …` : une seule option `--traffic` avec `@latest=100`, ou `api-rev1=100` pour revenir. Vérifiez avec `kn service describe api`.

</details>

**À faire :** basculez 100 % du trafic sur `rev2`, vérifiez, puis revenez à 100 % sur `rev1`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Le décompte est-il exactement 36 / 4 ? Pourquoi ?
2. Combien de temps a duré la création de l'API, comparée au démarrage à froid du frontend ? Que se passerait-il sans `--scale-min 1` ?
3. Comparez ce retour arrière avec `kubectl rollout undo` (Atelier 06) et `helm rollback` (Atelier 08).
4. Padel365 complète (base comprise) peut-elle tourner **entièrement** en CaaS ? Que faut-il pour la base ?

</div>

**À faire :** libérez le cluster : supprimez le namespace `padel365-caas`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Supprime les services Knative, la release Helm et la base de l'atelier
kubectl delete namespace padel365-caas
kubectl config set-context --current --namespace=default
```

---

## À retenir

* Le **CaaS** prend une image et rend une URL : le fournisseur gère nœuds, mise à l'échelle et réseau ; Knative est le moteur open source de plusieurs offres.
* Un service Knative = une **Configuration** (révisions immuables) + une **Route** (répartition du trafic) ; un *sidecar* `queue-proxy` mesure la charge de chaque pod.
* **Scale-to-zero** : aucun pod, aucun coût sans trafic ; en échange, un **démarrage à froid**, court pour nginx, long pour une JVM (`--scale-min`).
* Les **révisions** rendent la livraison progressive (90/10) et le retour arrière immédiats, sans outil supplémentaire.
* Le CaaS convient aux services **sans état** et au trafic irrégulier ; la base de données va vers un service managé.

Vous avez parcouru toute la chaîne : VM, conteneur, image, CI, orchestrateur, paquet, CaaS.

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : ateliers AWS Academy</strong></summary>

Votre formateur peut vous inscrire à un cours AWS Academy pour essayer un service de conteneurs managé par le fournisseur :

1. **Migrating a Web Application to Docker Containers** : conteneuriser une application existante (prolonge les Ateliers 03 et 04).
2. *(optionnel)* **Running Containers on a Managed Service** : faire tourner des conteneurs sur un service managé d'AWS (prolonge cet atelier).

</details>

---

## Critères de Validation (Checklist)

- [ ] `kubectl get pods -n knative-serving` et `-n kourier-system` : tous les pods `Running`.
- [ ] `kn service create web` a rendu une URL, et Padel365 s'est ouverte dans le navigateur sur le port `31080`.
- [ ] Les pods `web` (`2/2`) ont disparu sans trafic, et vous avez mesuré le démarrage à froid.
- [ ] Le décompte des 40 requêtes montre environ 90 % `rev1` et 10 % `rev2`, puis 100 % sur la révision choisie.
- [ ] Le namespace `padel365-caas` est supprimé.

---

🏁 C'est le dernier atelier du parcours.
