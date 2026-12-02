# Atelier 08 : Observabilité avec Prometheus et Grafana

### Objectifs Pédagogiques :
* **Exposer** les métriques de l'API Padel365 au format Prometheus (`/actuator/prometheus`) en ajoutant une dépendance Micrometer.
* **Configurer** la collecte de ces métriques par Prometheus avec un `ServiceMonitor`, et **vérifier** la cible.
* **Interroger** les métriques techniques et métier en PromQL (débit, latence p95, matchs enregistrés).
* **Construire** un tableau de bord Grafana : importer le tableau RED de l'équipe, puis y ajouter un panneau.
* **Déclencher** une alerte sur le taux d'erreurs et **expliquer** son cycle `Pending` → `Firing`.

> Programme MG7080 : chapitre 9 « Observabilité avec Prometheus, Grafana et OpenTelemetry » · Objectif 8 · Durée indicative : **45 min**

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). Le Learner Lab est démarré, AWS CloudShell est ouvert en région `us-east-1`, `ssh bootstrap` fonctionne et `kubectl get nodes` affiche 3 nœuds `Ready`. Tous les outils (Docker, `kubectl`, Helm, `k6`, `jq`) sont déjà sur `bootstrap`.
* **Fournis par le formateur :** l'URL du dépôt Padel365 et l'adresse du registre d'images de l'usine GitLab, votre identifiant GitLab.
* **Jeton GitLab :** il doit avoir les portées `read_repository`, `read_registry` et `write_registry`. Celui de l'[Atelier 01](../01-Git-Workflow-Collaboratif/README.md) (`read_repository`, `write_repository`) ne donne pas accès au registre : créez-en un nouveau (avatar → *Edit profile* → *Access* → *Personal access tokens* → *Generate token* → *Legacy token*).
* **Branche de départ :** `pratique-9.1-depart`.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**. Les pages Prometheus et Grafana s'ouvrent dans votre navigateur.

</div>

---

## Contexte Métier

L'Atelier 07 a bloqué les failles et la dette **avant** la mise en production : Quality Gate SonarQube, scan Trivy, SBOM, image signée. Reste un angle mort : **une fois en production, personne ne voit ce qui se passe**. Samedi soir, pic de fréquentation des clubs : le classement a mis dix secondes à s'afficher, puis a renvoyé des erreurs. L'équipe l'a appris le lundi, par les messages des joueurs.

L'équipe décide de rendre l'API **observable** :

1. l'API **expose** ses métriques (requêtes, erreurs, latence, mémoire, et une métrique métier : le nombre de matchs enregistrés) ;
2. **Prometheus** les collecte toutes les 15 secondes ;
3. **Grafana** les affiche selon la méthode **RED** (*Rate*, *Errors*, *Duration*) ;
4. une **alerte** prévient l'équipe quand plus de 5 % des réponses sont en erreur.

```text
API Padel365 (/actuator/prometheus)  <-- collecte toutes les 15 s --  Prometheus  -->  Grafana (tableau RED)
                                                                          |
                                                                          +--> règle d'alerte (> 5 % d'erreurs)
```

| Composant | Rôle | Équivalent côté logs (pile ELK) |
| :--- | :--- | :--- |
| **API Padel365** + Micrometer | **Mesure** et **expose** ses métriques sur `/actuator/prometheus` | L'application qui écrit ses logs |
| **Prometheus** | **Collecte** les métriques toutes les 15 s, les **stocke** et évalue les règles d'alerte | Logstash (collecte) + Elasticsearch (stockage) |
| **Grafana** | **Visualise** les métriques dans des tableaux de bord | Kibana |

Les **logs** racontent chaque événement ; les **métriques** comptent et mesurent dans le temps (combien, à quel rythme, en combien de temps). Les deux se complètent : on repère un problème sur un graphique de métriques, on l'explique dans les logs.

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Remplacez partout `<prenom>` par votre prénom en minuscules, sans accent (exemple : `lea`), `<identifiant>` par votre identifiant GitLab et `<registre>` par l'adresse du registre donnée par le formateur.
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, `Ctrl+O` puis `Entrée` pour enregistrer, `Ctrl+X` pour quitter. Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer l'environnement

### 0.1 Installer la pile de supervision dans le cluster

La pile **kube-prometheus-stack** installe Prometheus, son opérateur et Grafana. Lancez-la tout de suite : ses pods démarrent pendant que vous construisez l'image (exercice 1).

**AWS CloudShell**

```bash
ssh bootstrap
```

**Terminal `bootstrap`**

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  --version 94.4.0 --namespace monitoring --create-namespace \
  --set alertmanager.enabled=false \
  --set grafana.adminPassword=padel365 \
  --set grafana.service.type=NodePort --set grafana.service.nodePort=30300 \
  --set prometheus.service.type=NodePort --set prometheus.service.nodePort=30090 \
  --set prometheus.prometheusSpec.retention=1d
```

| Option | Rôle |
| :--- | :--- |
| `--version 94.4.0` | Version du chart figée : tout le monde installe la même chose |
| `alertmanager.enabled=false` | Pas d'envoi de notifications dans l'atelier : les alertes restent visibles dans Prometheus |
| `grafana.service…`, `prometheus.service…` | Grafana sur le port `30300` et Prometheus sur le port `30090` de chaque nœud |
| `retention=1d` | Les métriques sont gardées un jour : économise le disque des nœuds |

Le nom de la release, `kube-prometheus-stack`, compte : Prometheus ne collecte que les `ServiceMonitor` qui portent l'étiquette `release: kube-prometheus-stack`.

<details class="tip" markdown>
<summary><strong>Indice : <code>provided port is already allocated</code></strong></summary>

Un autre Service utilise déjà le port `30300` ou `30090` sur ce cluster. Retrouvez-le avec `kubectl get svc -A | grep -E "30300|30090"`, puis supprimez-le, ou relancez la commande avec un autre port (`30301`, `30091`) et utilisez ce port dans la suite.

</details>

### 0.2 Récupérer Padel365

**Terminal `bootstrap`**

```bash
git clone https://gitlab.local/padel365/padel365.git ~/padel365
cd ~/padel365
git switch pratique-9.1-depart
```

Git demande votre identifiant GitLab, puis votre **jeton** comme mot de passe.

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`**

```bash
helm uninstall padel365 -n padel365-dev
rm -rf ~/padel365
```

Puis reprenez l'étape 0.2. La pile de supervision peut rester installée : la commande de l'étape 0.1 est relançable.

</details>

---

## Exercice 1 : Exposer les métriques de l'application

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Spring Boot **mesure** déjà l'application (bibliothèque Micrometer) ; il manque seulement un **format d'exposition** que Prometheus sait lire.
* Une métrique **métier** (les matchs enregistrés) se déclare dans le code, comme une métrique technique.

</div>

### Étape 1 : Lire la configuration existante

**Terminal `bootstrap`**

```bash
sed -n '/^management:/,/^padel365:/p' api/src/main/resources/application.yaml
grep -n -A4 "Counter.builder" api/src/main/java/fr/padel365/match/MatchService.java
grep -n -A3 "actuator" api/pom.xml
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quels points d'accès `/actuator/…` la configuration rend-elle visibles ?
2. Quelle étiquette est ajoutée à **toutes** les métriques ? À quoi servira-t-elle dans les requêtes ?
3. Quel compteur le code de `MatchService` déclare-t-il ? Quand est-il incrémenté ?

</div>

### Étape 2 : Ajouter le format Prometheus

`/actuator/prometheus` est déclaré, mais rien ne le produit : il manque la bibliothèque qui écrit les métriques au format texte de Prometheus. Ouvrez `api/pom.xml` :

**Terminal `bootstrap`**

```bash
nano api/pom.xml
```

Juste **après** le bloc de la dépendance `spring-boot-starter-actuator`, ajoutez :

```xml
    <dependency>
      <groupId>io.micrometer</groupId>
      <artifactId>micrometer-registry-prometheus</artifactId>
    </dependency>
```

Pas de numéro de version : Spring Boot fixe celle qui lui correspond.

### Étape 3 : Construire et publier l'image

**Terminal `bootstrap`**

```bash
export IMAGE=<registre>/padel365/api
export TAG=metriques-<prenom>
docker login <registre> -u <identifiant>
docker build -t $IMAGE:$TAG api
docker push $IMAGE:$TAG
```

`docker login` demande votre jeton comme mot de passe. La construction (Dockerfile multi-stage de l'Atelier 02) prend trois à quatre minutes : Maven télécharge les dépendances, compile et lance les tests.

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Et le pipeline ?</strong></p>

En temps normal, c'est le pipeline Jenkins de l'Atelier 04 qui construit et publie l'image après une Merge Request. Ici, vous la construisez à la main, avec un tag personnel, pour rester indépendant des autres stagiaires.

</div>

<details class="tip" markdown>
<summary><strong>Indice : <code>docker login</code> ou <code>docker push</code> échoue</strong></summary>

* `unauthorized` ou `denied` : le jeton n'a pas la portée `write_registry`, ou l'identifiant est faux.
* `permission denied … docker.sock` : relancez `ssh bootstrap` (votre compte vient d'être ajouté au groupe `docker`), ou préfixez les commandes `docker` par `sudo`.

</details>

---

## Exercice 2 : Configurer la collecte Prometheus

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Avec l'opérateur Prometheus, on ne modifie pas la configuration de Prometheus : on **déclare** dans Kubernetes ce qu'il faut collecter (`ServiceMonitor`) et ce qu'il faut surveiller (`PrometheusRule`).
* PromQL calcule des **débits** (`rate`) et des **quantiles** (`histogram_quantile`) à partir des compteurs exposés par l'API.

</div>

### Étape 1 : Déployer l'API avec la collecte activée

Le cluster doit pouvoir télécharger votre image dans le registre de l'usine, qui demande une authentification. Le secret ci-dessous est attaché au compte de service `default` du namespace : tous les pods du namespace l'utilisent.

**Terminal `bootstrap`**

```bash
kubectl create namespace padel365-dev --dry-run=client -o yaml | kubectl apply -f -
read -rsp "Jeton GitLab : " JETON; echo
kubectl -n padel365-dev create secret docker-registry registre-usine \
  --docker-server=<registre> --docker-username=<identifiant> --docker-password="$JETON" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n padel365-dev patch serviceaccount default -p '{"imagePullSecrets":[{"name":"registre-usine"}]}'
helm upgrade --install padel365 charts/padel365 -n padel365-dev \
  --set db.password=formation \
  --set api.image.repo=$IMAGE --set api.image.tag=$TAG \
  --set web.replicas=0 \
  --set api.metrics.serviceMonitor.enabled=true \
  --set api.metrics.prometheusRule.enabled=true
kubectl -n padel365-dev rollout status deploy/padel365-api --timeout=300s
```

| Option | Rôle |
| :--- | :--- |
| `api.image.repo`, `api.image.tag` | Votre image, publiée à l'exercice 1 |
| `web.replicas=0` | Le frontend n'est pas utile ici : on observe l'API |
| `api.metrics.serviceMonitor.enabled=true` | Crée le `ServiceMonitor` : « collecte `/actuator/prometheus` toutes les 15 s » |
| `api.metrics.prometheusRule.enabled=true` | Crée la règle d'alerte sur le taux d'erreurs |

Résultat attendu : `deployment "padel365-api" successfully rolled out`.

<details class="tip" markdown>
<summary><strong>Indice : le pod reste en <code>ImagePullBackOff</code></strong></summary>

`kubectl -n padel365-dev describe pod -l app=padel365-api` affiche la raison en bas, dans `Events` :

* `unauthorized` : le secret `registre-usine` est faux (identifiant ou jeton) ; recréez-le avec la commande ci-dessus, puis `kubectl -n padel365-dev delete pod -l app=padel365-api`.
* `not found` : l'image ou le tag n'existe pas ; vérifiez `echo $IMAGE:$TAG` (variables perdues si vous avez rouvert le terminal) et le `docker push` de l'exercice 1.

</details>

### Étape 2 : Vérifier les métriques et le témoin de version

**Terminal `bootstrap`**

```bash
kubectl -n padel365-dev port-forward svc/padel365-api 8081:80 >/dev/null 2>&1 &
sleep 3
curl -s localhost:8081/api/version; echo
curl -s localhost:8081/actuator/prometheus | grep -E "^padel365_matchs|^http_server_requests_seconds_count" | head -5
```

Le premier `curl` affiche la version déployée, avec votre tag `metriques-<prenom>` dans le champ `commit`. Le second affiche des lignes au format Prometheus : `nom{étiquettes} valeur`.

### Étape 3 : Lire le ServiceMonitor

**Terminal `bootstrap`**

```bash
kubectl -n padel365-dev get servicemonitor padel365-api -o yaml | sed -n '/^  labels:/,/^  name:/p;/^spec:/,$p'
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Comment le `ServiceMonitor` désigne-t-il le Service de l'API à collecter ?
2. Que se passerait-il s'il ne portait pas l'étiquette `release: kube-prometheus-stack` ?
3. Pourquoi décrire la collecte dans le chart de l'application, plutôt que dans la configuration de Prometheus ?

</div>

### Étape 4 : Vérifier la cible dans Prometheus

Affichez l'adresse publique d'un nœud :

**AWS CloudShell** (ouvrez un second onglet CloudShell, ou quittez `bootstrap` avec `exit`)

```bash
aws ec2 describe-instances --filters Name=tag:Name,Values=k8s-control Name=instance-state-name,Values=running --query "Reservations[0].Instances[0].PublicIpAddress" --output text
```

Ouvrez `http://<IP du nœud>:30090/targets` dans votre navigateur. Cherchez le groupe de cibles dont le nom contient `padel365-dev/padel365-api` : il doit afficher `1 / 1 up`. Comptez jusqu'à une minute après le déploiement.

<details class="tip" markdown>
<summary><strong>Indice : la page ne s'ouvre pas, ou la cible n'apparaît pas</strong></summary>

* La page ne s'ouvre pas : le réseau de votre entreprise bloque peut-être les ports `30000-32767`. Suivez le secours par le port 80 de l'Atelier 00 (exercice 3, étape 3) avec la fin de commande `-n monitoring svc/kube-prometheus-stack-prometheus 80:9090`.
* Pas de cible `padel365` : vérifiez que le `ServiceMonitor` existe (`kubectl -n padel365-dev get servicemonitor`) et que les pods de la pile sont prêts (`kubectl -n monitoring get pods`).
* Cible `DOWN` avec une erreur `404` : l'image ne contient pas la dépendance de l'exercice 1 ; vérifiez `api/pom.xml`, reconstruisez et republiez l'image avec un nouveau tag.

</details>

### Étape 5 : Générer du trafic et interroger les métriques

Lancez la charge réaliste d'un samedi soir (20 utilisateurs pendant 4 minutes 30) en arrière-plan, et enregistrez trois matchs :

**Terminal `bootstrap`**

```bash
BASE_URL=http://localhost:8081 k6 run --quiet charge/samedi-soir.js >/tmp/k6.log 2>&1 &
for score in "6-4 6-3" "3-6 6-4 7-5" "6-1 6-2"; do
  curl -s -o /dev/null -w "%{http_code}\n" -X POST localhost:8081/api/matchs -H "Content-Type: application/json" \
    -d "{\"joueLe\":\"2026-12-01\",\"lieu\":\"Atelier 08\",\"joueurA1\":1,\"joueurA2\":2,\"joueurB1\":3,\"joueurB2\":4,\"score\":\"$score\"}"
done
```

Résultat attendu : trois fois `201`.

Ouvrez `http://<IP du nœud>:30090/query` et exécutez les requêtes suivantes (bouton **Execute**, onglet **Graph** pour les courbes) :

| Question | Requête PromQL |
| :--- | :--- |
| Combien de matchs enregistrés ? | `padel365_matchs_enregistres_total` |
| Combien de requêtes par seconde, par route ? | `sum(rate(http_server_requests_seconds_count{application="padel365-api", uri!~"/actuator.*"}[1m])) by (uri)` |
| En combien de temps 95 % des requêtes répondent-elles ? | `histogram_quantile(0.95, sum(rate(http_server_requests_seconds_bucket{application="padel365-api", uri!~"/actuator.*"}[5m])) by (le, uri))` |

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi la métrique `http_server_requests_seconds_count` ne s'affiche-t-elle presque jamais seule, mais dans un `rate(…)` ?
2. Que signifie le `[1m]` de la deuxième requête ?
3. Quelle route est la plus lente au 95e centile ? Pourquoi regarder le p95 plutôt que la moyenne ?

</div>

---

## Exercice 3 : Construire le tableau de bord Grafana et déclencher l'alerte

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un tableau de bord est un **fichier JSON** : l'équipe le versionne dans Git (`monitoring/`) et l'importe, comme du code.
* Une alerte passe par l'état `Pending` (condition vraie, durée pas encore atteinte) avant `Firing` : cela évite d'alerter pour un pic de quelques secondes.

</div>

### Étape 1 : Importer le tableau de bord RED

Le tableau de bord de l'équipe est dans `monitoring/grafana-padel365-red.json`. Importez-le par l'API de Grafana :

**Terminal `bootstrap`**

```bash
kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80 >/dev/null 2>&1 &
sleep 3
jq '{dashboard: (del(.id)), overwrite: true}' monitoring/grafana-padel365-red.json \
  | curl -s -u admin:padel365 -H "Content-Type: application/json" -X POST localhost:3000/api/dashboards/db -d @- ; echo
```

Résultat attendu : une réponse contenant `"status":"success"` et `"uid":"padel365-red"`.

Ouvrez `http://<IP du nœud>:30300/d/padel365-red` dans votre navigateur, connectez-vous (`admin` / `padel365`), puis choisissez `padel365-dev` dans la liste **Namespace** en haut du tableau.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quels panneaux correspondent au **R**, au **E** et au **D** de la méthode RED ?
2. Le panneau « Matchs enregistrés » affiche-t-il les trois matchs de l'exercice 2 ? Combien la charge `k6` en a-t-elle ajouté ?

</div>

### Étape 2 : Simuler une panne et observer l'alerte

L'API sait simuler des pannes pour les démonstrations : renvoyons 20 % d'erreurs sur `/api/classement`.

**Terminal `bootstrap`**

```bash
helm upgrade padel365 charts/padel365 -n padel365-dev --reuse-values --set api.demo.tauxErreurs=0.2
kubectl -n padel365-dev rollout status deploy/padel365-api --timeout=300s
pkill -f "port-forward svc/padel365-api"
kubectl -n padel365-dev port-forward svc/padel365-api 8081:80 >/dev/null 2>&1 &
sleep 3
BASE_URL=http://localhost:8081 k6 run --quiet --duration 4m charge/erreurs.js >/tmp/k6-erreurs.log 2>&1 &
```

Le changement de configuration a redémarré le pod de l'API : le tunnel `port-forward` vers l'ancien pod est relancé.

Dans Grafana, observez le panneau **Errors** monter vers 20 % en une à deux minutes. Puis ouvrez `http://<IP du nœud>:30090/alerts` : l'alerte `Padel365TauxErreursEleve` passe à l'état **Pending**.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Lisez la règle : `kubectl -n padel365-dev get prometheusrule padel365-api -o yaml | grep -A3 "alert:"`. Au bout de combien de temps l'alerte passera-t-elle de `Pending` à `Firing` ? Pourquoi ce délai ?
2. Sans cette alerte, comment l'équipe aurait-elle appris la panne ?

</div>

### Étape 3 : Ajouter votre propre panneau

Le service commercial veut suivre l'activité : le nombre de matchs enregistrés sur les 5 dernières minutes.

1. Sur le tableau **Padel365 · RED**, cliquez sur **Edit** (en haut à droite), puis, dans le volet **Add**, cliquez sur la vignette **Panel** (« Drag or click to add a panel »).
2. Sur le nouveau panneau, cliquez sur **Edit visualization**.
3. Dans l'éditeur de requête, passez de **Builder** à **Code**, puis saisissez :

    ```text
    sum(increase(padel365_matchs_enregistres_total{namespace="$namespace"}[5m]))
    ```

4. Cliquez sur **Run queries** : la courbe s'affiche.

    ![Éditeur de panneau de Grafana : source Prometheus, bascule Builder / Code, bouton Run queries](img/atelier08-grafana-editeur-panneau.png)

5. Dans le volet de droite, donnez au panneau le titre `Matchs enregistrés (5 min) - <prenom>`.
6. Cliquez sur **Save**, confirmez l'enregistrement, puis sur **Back** pour revenir au tableau.

Il vous reste du temps ? Ajoutez d'autres panneaux à partir des requêtes de l'exercice 2, ou d'une métrique repérée dans `/actuator/prometheus` (`jvm_threads_live_threads`, `hikaricp_connections_active`…).

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelle différence entre `increase(…[5m])` et la valeur brute du compteur ?
2. Le tableau modifié n'existe que dans Grafana. Que faudrait-il faire pour que l'équipe le retrouve après une réinstallation ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : les traces avec OpenTelemetry</strong></summary>

Les métriques disent **qu'**une route est lente ; les **traces** disent **où** le temps est passé (contrôleur, service, requête SQL). Le chart sait ajouter à l'API l'agent Java OpenTelemetry, sans modifier le code : `--set api.otel.enabled=true`. L'agent envoie les traces en OTLP à un **OpenTelemetry Collector** (`otel-collector:4318`), qui les transmet à **Grafana Tempo**. Avec `--set api.demo.latenceClassementMs=2000`, la trace d'un appel à `/api/classement` montre alors où se trouvent les deux secondes. Le collecteur et Tempo ne sont pas installés sur le cluster de la formation : la démonstration est faite par le formateur.

</details>

### Étape 4 : Arrêter la panne et libérer le cluster

**Terminal `bootstrap`**

```bash
pkill -f "k6 run"; pkill -f "port-forward"
helm uninstall padel365 -n padel365-dev
kubectl delete namespace padel365-dev
```

Gardez la pile de supervision si le formateur la réutilise en démonstration ; sinon, supprimez-la avec `helm uninstall kube-prometheus-stack -n monitoring`.

---

## À retenir

* L'application **expose** ses métriques (Micrometer, `/actuator/prometheus`), y compris des métriques **métier** déclarées dans le code ; Prometheus vient les **chercher** à intervalle régulier.
* Avec l'opérateur Prometheus, la collecte et les alertes se **déclarent** dans Kubernetes (`ServiceMonitor`, `PrometheusRule`), et sont livrées avec le chart de l'application.
* PromQL transforme des compteurs en indicateurs : débit (`rate`), progression (`increase`), latence au 95e centile (`histogram_quantile`).
* La méthode **RED** (*Rate*, *Errors*, *Duration*) suffit à juger la santé d'un service ; le tableau de bord est un fichier JSON versionné, importé comme du code.
* Une alerte attend une **durée** (`for`) avant de se déclencher : `Pending`, puis `Firing`. Elle avertit l'équipe avant les utilisateurs.

L'usine logicielle est complète : le code est relu, construit, testé, sécurisé, déployé en GitOps, et désormais **observé**. Le chapitre 10 ouvre la suite : l'**AIOps**, qui exploite ces métriques pour détecter les anomalies et en trouver la cause, et les perspectives du DevOps (assistants de code IA, plateformes internes de développement).

---

## Critères de Validation (Checklist)

- [ ] `curl -s localhost:8081/actuator/prometheus` (tunnel ouvert) affiche `padel365_matchs_enregistres_total`.
- [ ] `curl -s localhost:8081/api/version` affiche votre tag `metriques-<prenom>`.
- [ ] Dans `http://<IP du nœud>:30090/targets`, le groupe `padel365-dev/padel365-api` affiche `1 / 1 up`.
- [ ] La requête `padel365_matchs_enregistres_total` renvoie une valeur d'au moins 3.
- [ ] Le tableau **Padel365 · RED** affiche des courbes pour le namespace `padel365-dev`, dont le panneau **Errors** pendant la panne simulée.
- [ ] L'alerte `Padel365TauxErreursEleve` a été vue à l'état **Pending**, et vous savez expliquer quand elle passerait à **Firing**.
- [ ] Votre panneau `Matchs enregistrés (5 min) - <prenom>` est enregistré dans le tableau.
