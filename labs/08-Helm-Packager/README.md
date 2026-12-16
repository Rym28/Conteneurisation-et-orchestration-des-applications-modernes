# Atelier 08 : Composants complémentaires, Helm et sidecar

### Objectifs Pédagogiques :
* **Lire** la structure d'un chart Helm : `Chart.yaml`, `values.yaml`, gabarits (`templates/`).
* **Rendre** et **valider** un chart sans rien installer (`helm template`, `helm lint`).
* **Installer** la même application dans deux environnements, `dev` et `prod`, en ne changeant **que les valeurs**.
* **Mettre à jour**, consulter l'**historique** et **revenir en arrière** d'une release.
* **Ajouter** un conteneur *sidecar* à un pod, et **situer** le maillage de services (Istio) qui en injecte un dans chaque pod.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** `bootstrap` et le cluster de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md).
* **Branche :** `main`, dossier `charts/padel365`.
* **Votre jeton GitLab** (portée `read_registry`), comme à l'Atelier 06.
* **Ateliers 06 et 07 :** pas obligatoires. `atelier 08` libère le cluster (étape 0) : vous partez d'un cluster libre.
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

Pour déployer Padel365, il a fallu trois manifestes, un `sed` pour le registre, des `patch` pour le NodePort et le registre privé. Et il faut tout refaire, un peu différemment, pour la production : 3 répliques, plus de ressources, un mot de passe qui ne vient pas de Git.

**Helm** est le gestionnaire de paquets de Kubernetes. Un **chart** est un modèle de manifestes avec des trous ; les **valeurs** remplissent les trous. Une **release** est une installation du chart, avec un historique de versions.

```text
charts/padel365/                     helm install / upgrade
├── Chart.yaml       (nom, version)          │
├── values.yaml      (valeurs par défaut) ───┤
├── values-prod.yaml (surcharges prod)  ─────┤──► manifestes rendus ──► release « padel365 »
└── templates/*.yaml (gabarits {{ }}) ───────┘                          révision 1, 2, 3…
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses.
* Les fichiers à compléter contiennent des `???` : remplacez-les avec `micro` (`Ctrl+S` pour enregistrer, `Ctrl+Q` pour quitter).
* **Toutes les commandes sont données** : copiez-les dans le terminal (`Ctrl+Maj+V` pour coller).
* Chaque fichier à compléter a sa **réponse** dans un encadré replié : ouvrez-le si vous bloquez plus de 2 minutes.
* Pour repartir de zéro à tout moment, relancez `atelier 08` : il libère le cluster.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** préparez l'atelier : Padel365 à jour sur `main`, et un cluster libre.

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare le terminal pour cet atelier (Padel365 à jour sur main, cluster libre)
atelier 08
# Le cluster est libre : aucun namespace padel365*
kubectl get namespaces
```

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 08</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Elle place le dépôt sur la branche de départ `main`, à jour.
4. Elle supprime ce que les Ateliers 06 à 08 ont pu laisser dans le cluster (releases Helm et namespaces `padel365`, `padel365-dev`, `padel365-prod`) : vous partez d'un cluster libre.
5. Elle calcule votre nom de domaine `padel365.<ip-de-k8s-control>.sslip.io` et le range dans la variable `HOTE`.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

---

## Exercice 1 : Anatomie d'un chart

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un gabarit est un manifeste YAML avec des expressions `{{ .Values.… }}` remplacées au rendu.
* `helm template` montre exactement ce qui sera envoyé au cluster, **sans rien installer** : le réflexe avant toute installation.

</div>

**À faire :** affichez le chart, ses valeurs par défaut et le gabarit des Services.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Fichiers du chart
find charts/padel365 -type f
# Identité du chart : version du chart et version de l'application
cat charts/padel365/Chart.yaml
# Valeurs par défaut
cat charts/padel365/values.yaml
# Gabarit des Services : repérez les {{ }}
cat charts/padel365/templates/services.yaml
```

**À faire :** rendez le chart avec un NodePort pour le frontend, et regardez le Service obtenu.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Rendu local avec deux valeurs changées en ligne de commande ; --show-only : seulement le gabarit des Services
# (une seule commande sur 3 lignes)
helm template essai charts/padel365 --show-only templates/services.yaml \
  --set web.service.type=NodePort \
  --set web.service.nodePort=30365
# Vérifie la syntaxe du chart et les bonnes pratiques
helm lint charts/padel365
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quelle différence entre `version` et `appVersion` dans `Chart.yaml` ? Laquelle change quand l'équipe livre l'API 1.4.1 ?
2. Dans `services.yaml`, quelle condition fait apparaître la ligne `nodePort:` ? Que se passe-t-il si `web.service.type` reste `ClusterIP` ?

</div>

---

## Exercice 2 : Installer en `dev`

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Vos réglages vont dans **votre** fichier de valeurs : le chart, lui, ne change pas.
* `helm install` crée une **release** : un nom, un namespace, une révision.

</div>

### Étape 1 : Votre fichier de valeurs

**À faire :** copiez le squelette `valeurs-formation.yaml` dans votre dossier personnel et remplacez les `???` à l'aide du tableau.

| `???` | Valeur |
|---|---|
| secret d'accès au registre | `gitlab-registry` |
| registre (deux fois) | l'adresse affichée par `echo $REGISTRE` |
| image de l'API / du frontend | `api` / `web` |
| type et port du Service web | `NodePort`, `30365` |

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# L'adresse du registre, à recopier dans le fichier
echo $REGISTRE
# Copie le squelette dans votre dossier personnel
cp ~/labs/08-Helm-Packager/fichiers/valeurs-formation.yaml ~
# Complète les ???
micro ~/valeurs-formation.yaml
# Contrôle : le rendu doit réussir et les images doivent venir de votre registre
helm template essai charts/padel365 -f ~/valeurs-formation.yaml | grep image:
```

<details class="success" markdown>
<summary><strong>Réponse : valeurs-formation.yaml complété</strong> (remplacez <code>&lt;REGISTRE&gt;</code> par la sortie de <code>echo $REGISTRE</code>)</summary>

```yaml
imagePullSecrets: [{ name: gitlab-registry }]
api:
  image: { repo: <REGISTRE>/padel365/padel365/api }
web:
  image: { repo: <REGISTRE>/padel365/padel365/web }
  service: { type: NodePort, nodePort: 30365 }
```

</details>

### Étape 2 : Installer

**À faire :** créez le namespace `padel365-dev` et son secret de registre, puis installez la release `padel365`.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Crée le namespace de dev
kubectl create namespace padel365-dev
# Votre identifiant GitLab, puis votre jeton (rien ne s'affiche pendant la saisie du jeton)
read -rp "Identifiant GitLab : " IDENT
read -rsp "Jeton GitLab : " JETON; echo
# Secret d'accès au registre privé (une seule commande sur 3 lignes)
kubectl create secret docker-registry gitlab-registry -n padel365-dev \
  --docker-server=$REGISTRE \
  --docker-username="$IDENT" --docker-password="$JETON"
# Installe la release « padel365 » et attend que tout soit prêt (2 à 3 minutes)
helm install padel365 charts/padel365 -n padel365-dev -f ~/valeurs-formation.yaml --wait --timeout 5m
# Releases du namespace, puis objets créés
helm list -n padel365-dev
kubectl get all -n padel365-dev
# Ce que Helm a enregistré dans le namespace
kubectl get secrets -n padel365-dev
```

**À faire :** affichez l'adresse de Padel365, puis ouvrez-la dans votre navigateur.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# L'adresse à ouvrir dans votre navigateur ($HOTE désigne k8s-control, préparé par « atelier 08 »)
echo http://$HOTE:30365
```

![Padel365 installée par Helm dans padel365-dev, ouverte sur le NodePort 30365](img/atelier08-navigateur-dev.png)

<details class="tip" markdown>
<summary><strong>Indice : l'installation échoue ou dépasse le délai</strong></summary>

* `Error: INSTALLATION FAILED: ... provided port is already allocated` : un autre Service utilise déjà `30365` (`kubectl get svc -A | grep 30365`).
* Délai dépassé : `kubectl get pods -n padel365-dev`, puis `kubectl describe pod` sur le pod en erreur. `ImagePullBackOff` : secret absent, mauvais jeton, ou `repo` erroné dans votre fichier.
* Après correction : `helm upgrade --install` (mêmes options) reprend la release.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Comparez avec les Ateliers 06 et 07 : combien de commandes `sed` et `patch` avez-vous écrites cette fois ?
2. Où Helm range-t-il l'historique de la release ?

</div>

---

## Exercice 3 : Mettre à jour et revenir en arrière

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Chaque `helm upgrade` crée une **révision** ; `helm rollback` réinstalle une révision précédente, **toutes ressources confondues** (pas seulement une image).

</div>

**À faire :** passez l'API en version `1.4.1` et à 2 répliques, consultez l'historique et les valeurs de la release, puis revenez à la révision 1.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Mise à jour : mêmes valeurs, plus deux surcharges (une seule commande sur 3 lignes)
helm upgrade padel365 charts/padel365 -n padel365-dev -f ~/valeurs-formation.yaml --wait \
  --set api.image.tag=1.4.1 \
  --set api.replicas=2
# Historique des révisions
helm history padel365 -n padel365-dev
# Valeurs fournies à la révision en cours
helm get values padel365 -n padel365-dev
# Image et nombre de répliques de l'API
kubectl get deploy padel365-api -n padel365-dev -o wide
```

**À faire :** revenez à la révision 1, puis regardez l'historique et l'API.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Réinstalle la révision 1 de la release
helm rollback padel365 1 -n padel365-dev --wait
# Une révision 3 apparaît : le retour arrière
helm history padel365 -n padel365-dev
# Image et nombre de répliques de l'API après le retour arrière
kubectl get deploy padel365-api -n padel365-dev -o wide
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Après le retour arrière, combien de répliques et quelle image ? Le retour arrière a-t-il créé une nouvelle révision ?
2. Que ferait `helm upgrade padel365 charts/padel365 -n padel365-dev --set api.image.tag=1.4.1` **sans** `-f ~/valeurs-formation.yaml` ? (Testez avec `helm template` si vous hésitez.)

</div>

---

## Exercice 4 : Le même chart en `prod`

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un environnement = un namespace + un **empilement de fichiers de valeurs** ; le dernier fichier l'emporte, puis les `--set`.
* En production, le mot de passe n'est **jamais écrit dans Git** : il est fourni au moment de l'installation.

</div>

**À faire :** lisez les surcharges de production, créez le namespace `padel365-prod` et son secret de registre, puis installez en empilant trois fichiers de valeurs et un mot de passe tiré au hasard.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Ce que la production change
cat charts/padel365/values-prod.yaml
# Crée le namespace de prod
kubectl create namespace padel365-prod
# Nouveau terminal depuis l'exercice 2 ? Ressaisissez d'abord IDENT et JETON (les deux commandes read de l'exercice 2)
kubectl create secret docker-registry gitlab-registry -n padel365-prod \
  --docker-server=$REGISTRE \
  --docker-username="$IDENT" --docker-password="$JETON"
# Vos valeurs, puis celles de prod, puis l'adaptation au cluster de formation (le dernier -f l'emporte) ;
# le mot de passe de la base est tiré au hasard par openssl, il n'est écrit dans aucun fichier
# (une seule commande sur 5 lignes, 3 minutes environ)
helm install padel365 charts/padel365 -n padel365-prod --wait --timeout 6m \
  -f ~/valeurs-formation.yaml \
  -f charts/padel365/values-prod.yaml \
  -f ~/labs/08-Helm-Packager/fichiers/prod-formation.yaml \
  --set db.password=$(openssl rand -base64 18)
# Les Deployments de prod : comparez les répliques avec dev (exercice 2)
kubectl get deploy -n padel365-prod
```

Le troisième fichier, `prod-formation.yaml`, change seulement le port (`30366`), pour que dev et prod cohabitent sur le même cluster.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de répliques de l'API et du web en `prod` ? D'où vient chaque valeur (`values.yaml`, votre fichier, `values-prod.yaml`, `--set`) ?
2. Inversez mentalement les deux premiers `-f` : quelle valeur de `api.replicas` obtiendrait-on ? Pourquoi ?
3. Le mot de passe de la base de prod est-il dans Git ? Où Kubernetes l'a-t-il rangé (`kubectl get secret -n padel365-prod`) ? Qui le connaît ?
4. Dans une chaîne GitOps (Argo CD, Flux), qu'est-ce qui lancerait `helm upgrade` à votre place ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : questions 1, 2 et 4</strong></summary>

* Questions 1 et 2 : `helm get values padel365 -n padel365-prod --all` montre les valeurs finales ; quand deux fichiers donnent la même clé, c'est le **dernier** `-f` qui gagne.
* Question 3 : le chart range `db.password` dans le Secret `padel365-db` ; `openssl` l'a tiré au hasard et ne l'a affiché nulle part.
* Question 4 : en GitOps, la source de vérité est le dépôt Git ; un outil installé **dans le cluster** compare en permanence ce dépôt à ce qui tourne.

</details>

---

## Exercice 5 : Un sidecar dans le pod web (composant complémentaire)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un pod peut contenir **plusieurs conteneurs** : ils partagent la même adresse réseau (`localhost`) et peuvent partager des volumes.
* C'est le motif **sidecar** : un conteneur d'appoint (proxy, collecte de journaux, sonde) à côté de l'application, sans la modifier.

</div>

**À faire :** dans `padel365-dev`, ajoutez au pod web un conteneur `sonde` qui interroge nginx (`/healthz`, port `8080`) toutes les 5 secondes : copiez le fichier fourni, complétez ses deux `???`, appliquez-le, puis lisez les journaux de la sonde.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Copie le conteneur à ajouter, puis complétez les deux ??? (Ctrl+S, Ctrl+Q)
cp ~/labs/08-Helm-Packager/fichiers/sonde.yaml ~/sonde.yaml
micro ~/sonde.yaml
# Ajoute ce second conteneur au pod web
kubectl patch deploy padel365-web -n padel365-dev --patch-file ~/sonde.yaml
kubectl rollout status deploy/padel365-web -n padel365-dev
# Journaux du conteneur sonde (-c choisit le conteneur) : healthz 200
kubectl logs -n padel365-dev deploy/padel365-web -c sonde --tail=5
```

| `???` | Indice |
| :--- | :--- |
| `name` | le nom que `kubectl logs … -c` attend, dans la dernière commande |
| l'hôte joint par `curl` | les conteneurs d'un même pod partagent la même adresse réseau : quel nom désigne « cette machine-ci » ? |

<details class="success" markdown>
<summary><strong>Réponse : les deux ???</strong></summary>

* `name: sonde`
* l'hôte : `localhost` (la sonde et nginx sont dans le même pod, donc sur la même adresse) ; la ligne devient :

```text
            - while true; do curl -s -o /dev/null -w "healthz %{http_code}\n" localhost:8080/healthz; sleep 5; done
```

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Le conteneur `sonde` joint nginx par `localhost` : qu'est-ce que cela prouve sur le réseau d'un pod ?
2. Citez un sidecar que vous croiserez en production (maillage de services, collecte de journaux…). Avec Istio, chaque pod affiche ainsi un conteneur de plus : `2/2`.

</div>

**À faire :** ce sidecar a été ajouté à la main, hors du chart. Mettez à jour la release (frontend en 1.4.1), puis regardez si le sidecar existe toujours, et si Helm le connaît.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Mise à jour de la release : seul le tag du frontend change (une seule commande sur 2 lignes)
helm upgrade padel365 charts/padel365 -n padel365-dev -f ~/valeurs-formation.yaml --wait \
  --set web.image.tag=1.4.1
# Le pod web, vu par le cluster : READY 2/2 = deux conteneurs, dont la sonde
kubectl get pods -n padel365-dev
# Ce que Helm a déployé : aucune ligne = Helm ne connaît pas la sonde
helm get manifest padel365 -n padel365-dev | grep sonde
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

3. Le sidecar a-t-il survécu à la mise à jour ? Helm le connaît-il ? Pourquoi cette situation est-elle dangereuse (nouvel environnement, réinstallation, audit) ? Où faudrait-il le déclarer ?
4. Dans un maillage de services (Istio, Linkerd), qui injecte le proxy *sidecar* dans chaque pod, sans toucher au chart ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : questions 3 et 4</strong></summary>

* Question 3 : relancez `helm get manifest … | grep sonde` ; si Helm ne connaît pas la sonde, que se passera-t-il en installant ce chart sur un nouveau cluster ?
* Question 4 : quand un pod est créé, Kubernetes peut le faire modifier par un programme du maillage avant de le lancer : un *webhook d'admission*. Le namespace porte une étiquette qui l'active.

</details>

**À faire :** libérez le cluster : désinstallez les deux releases et supprimez leurs namespaces.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Désinstalle la release de prod
helm uninstall padel365 -n padel365-prod
# Désinstalle la release de dev
helm uninstall padel365 -n padel365-dev
# Supprime ensuite les namespaces (et leurs volumes)
kubectl delete namespace padel365-prod padel365-dev
```

---

## À retenir

* Un **chart** = des gabarits + des valeurs par défaut ; une **release** = une installation nommée, avec un historique de révisions.
* `helm template` et `helm lint` vérifient **avant** d'installer ; `helm get values` montre ce qui a été fourni.
* Un environnement se décrit par un **empilement de valeurs** (`-f` puis `--set`, le dernier l'emporte) : même chart, mêmes images, réglages différents.
* `helm upgrade` / `helm rollback` versionnent **toute** l'application, pas seulement une image.
* Les secrets de production ne sont **jamais dans Git** : fournis à l'installation, ou mieux, créés par un coffre (Vault, SOPS, External Secrets) et seulement référencés par le chart.
* Un pod peut contenir plusieurs conteneurs qui partagent `localhost` : le **sidecar** ajoute une fonction (proxy, journaux, sonde) sans toucher à l'application ; un **service mesh** en injecte un dans chaque pod.

Padel365 s'installe maintenant en une commande. Reste une question d'exploitation : qui gère le cluster, et faut-il tout opérer soi-même ? L'Atelier 09 passe chez un fournisseur cloud : migrer une application installée sur des VM vers des conteneurs, et publier son image dans le registre managé d'AWS (Amazon ECR).

---

## Critères de Validation (Checklist)

- [ ] `helm lint charts/padel365` : `0 chart(s) failed`, et vous savez lire un gabarit `{{ .Values… }}`.
- [ ] `helm list -n padel365-dev` montre la release `padel365`, et Padel365 s'ouvre sur `http://<IP d'un nœud>:30365`.
- [ ] `helm history` montre 3 révisions : installation, mise à jour (1.4.1, 2 répliques), retour arrière.
- [ ] En `prod`, l'API tourne en 3 répliques, avec un mot de passe de base tiré au hasard, écrit dans aucun fichier.
- [ ] Le pod web de `padel365-dev` a affiché `2/2` et les journaux du conteneur `sonde` montraient `healthz 200`.
- [ ] Les deux releases sont désinstallées et leurs namespaces supprimés.

---

👉 Rendez-vous à l'[Atelier 09 : Migrer une application web vers des conteneurs (AWS Academy)](../09-Migrer-Docker-AWS-Academy/README.md).
