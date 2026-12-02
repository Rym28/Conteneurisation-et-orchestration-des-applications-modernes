# Atelier 03 : Orchestration de conteneurs avec Kubernetes et Helm

### Objectifs Pédagogiques :
* **Identifier** dans des manifestes Kubernetes le rôle d'un Deployment, d'un Service et d'un StatefulSet.
* **Compléter** un template Helm à partir des valeurs du chart (`.Values`) et d'une fonction d'aide (`include`).
* **Paramétrer** un déploiement par un fichier de valeurs personnel superposé aux valeurs d'environnement.
* **Déployer** Padel365 sur le cluster en une **release** Helm, **vérifier** la version servie et **constater** que Kubernetes remplace un pod supprimé.
* **Réagir** à une livraison défectueuse : vérifier que le service continue, puis revenir à la révision saine (`helm rollback`).
* **Calculer** les ressources réservées par le déploiement et **expliquer** leur effet sur le coût du cluster.

> Programme MG7080 : chapitre 4 « Orchestration de conteneurs avec Kubernetes et Helm » · Objectif 3 · Durée indicative : **45 min**

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) : AWS CloudShell, `ssh bootstrap`, cluster `k8s-control`, `k8s-worker-1`, `k8s-worker-2` à l'état `Ready`. `kubectl` et `helm` sont prêts sur `bootstrap`.
* **Fournis par le formateur :** l'URL du dépôt Padel365 sur GitLab, votre identifiant et votre jeton GitLab, et l'**adresse du registre d'images** de l'usine (notée `<REGISTRE>` ci-dessous).
* **Branche de départ :** `pratique-4.2-depart`.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**.

</div>

---

## Contexte Métier

À l'Atelier 02, Padel365 est devenu un ensemble d'images Docker (API, frontend) lancées par Docker Compose : plus de « ça marche sur mon poste ». Mais Compose tourne sur **un seul hôte**. Si la machine tombe, Padel365 tombe ; si un conteneur plante, personne ne le relance ; et le samedi soir, quand tous les joueurs saisissent leurs matchs en même temps, impossible d'ajouter une copie de l'API.

L'équipe passe sur le cluster Kubernetes :

1. **Kubernetes** maintient l'état demandé : nombre de répliques, redémarrage automatique, répartition sur les nœuds.
2. **Helm** emballe tous les manifestes de Padel365 dans un **chart** paramétrable : le même chart sert pour `dev` et pour la production, seules les **valeurs** changent.

| Terme Helm | Ce que c'est pour Padel365 |
| :--- | :--- |
| **Chart** | Le dossier `charts/padel365` : les manifestes de Padel365 transformés en **templates** |
| **Values** | Les réglages injectés dans les templates : répliques, images, ressources, type de Service |
| **Release** | Une installation du chart dans le cluster, ici `padel365` dans `padel365-dev` |
| **Révision** | Chaque installation, mise à jour ou retour arrière d'une release, numérotée |

Votre mission : compléter le chart, le paramétrer pour votre cluster, déployer Padel365 dans le namespace `padel365-dev`, puis survivre à une mauvaise livraison.

```text
helm upgrade --install  ->  Deployment padel365-api (2 répliques) + Service
                            Deployment padel365-web (1 réplique)  + Service NodePort 30365
                            StatefulSet padel365-db (PostgreSQL)  + Service + volume
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, puis `Ctrl+O` et `Entrée` pour enregistrer, `Ctrl+X` pour quitter. Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**AWS CloudShell**

```bash
ssh bootstrap
```

**Terminal `bootstrap`**

```bash
kubectl get nodes
git clone https://gitlab.local/padel365/padel365.git ~/padel365-k8s
cd ~/padel365-k8s
git switch pratique-4.2-depart
ls k8s charts/padel365 charts/padel365/templates
```

Git demande votre identifiant GitLab, puis votre **jeton d'accès** comme mot de passe. Les 3 nœuds doivent être `Ready`.

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

**Terminal `bootstrap`**

```bash
helm uninstall padel365 -n padel365-dev
kubectl delete namespace padel365-dev
rm -rf ~/padel365-k8s
```

Puis reprenez l'étape 0.

</details>

---

## Exercice 1 : Lire les objets Kubernetes de Padel365

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un **Deployment** maintient N copies identiques d'un pod ; un **Service** leur donne une adresse stable ; un **StatefulSet** garde à la base de données son identité et son disque.
* Les **requests** réservent des ressources sur un nœud : ce sont elles qui remplissent le cluster, donc la facture.

</div>

### Étape 1 : Les manifestes « à la main »

Le dossier `k8s/` contient Padel365 écrit en manifestes Kubernetes bruts :

**Terminal `bootstrap`**

```bash
cat k8s/api.yaml
grep -n "kind:" k8s/*.yaml
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quels types d'objets (`kind`) Padel365 utilise-t-il ? Lequel garde les données de la base ?
2. Dans `k8s/api.yaml`, comment le Service `padel365-api` trouve-t-il les pods de l'API ?
3. Quelle différence faites-vous entre `readinessProbe` et `livenessProbe` ?
4. Pour déployer ces manifestes en production avec 3 répliques et un autre mot de passe, que faudrait-il faire ?

</div>

### Étape 2 : Le chart Helm

Le chart `charts/padel365/` produit les mêmes objets, mais ses templates lisent leurs réglages dans des fichiers de **valeurs** :

**Terminal `bootstrap`**

```bash
cd ~/padel365-k8s/charts/padel365
cat Chart.yaml
cat values.yaml
cat values-dev.yaml
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de répliques de l'API `values.yaml` prévoit-il ? Et `values-prod.yaml` (`grep -A2 "^api:" values-prod.yaml`) ?
2. Quelle est la différence entre `version` et `appVersion` dans `Chart.yaml` ?
3. Quelle quantité de mémoire une réplique de l'API **réserve**-t-elle (`requests`) ? Jusqu'où peut-elle **monter** (`limits`) ?

</div>

---

## Exercice 2 : Compléter le template de l'API

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un template Helm est un manifeste Kubernetes où certaines valeurs sont remplacées par des expressions `{{ … }}`, calculées au déploiement.
* `.Values.api.replicas` lit une valeur ; `include` appelle une fonction d'aide de `_helpers.tpl` ; `toYaml` recopie tout un bloc.

</div>

### Étape 1 : Repérer les trous

Le template `templates/web-deployment.yaml` est complet : il vous sert de modèle. Dans `templates/api-deployment.yaml`, trois expressions ont été remplacées par `???` :

**Terminal `bootstrap`**

```bash
grep -n "???" templates/api-deployment.yaml
grep -n "{{" templates/web-deployment.yaml
```

### Étape 2 : Les compléter

**Terminal `bootstrap`**

```bash
nano templates/api-deployment.yaml
```

Remplacez chaque `???` :

| Ligne | Ce qu'il faut obtenir |
| :--- | :--- |
| `replicas: ???` | le nombre de répliques de l'API lu dans les valeurs |
| `image: ???` | l'image complète `repo:tag` de l'API, calculée par la fonction `padel365.image` |
| sous `resources:`, `???` | tout le bloc `resources` de l'API, recopié depuis les valeurs |

<details class="tip" markdown>
<summary><strong>Indice : s'inspirer du frontend</strong></summary>

Les lignes équivalentes de `web-deployment.yaml` sont :

```yaml
  replicas: {{ .Values.web.replicas }}
          image: {{ include "padel365.image" .Values.web }}
            {{- toYaml .Values.web.resources | nindent 12 }}
```

Il suffit de viser `api` au lieu de `web`. Gardez exactement l'indentation de la ligne `???` que vous remplacez.

</details>

### Étape 3 : Vérifier le rendu sans rien déployer

**Terminal `bootstrap`**

```bash
helm lint .
helm template padel365 . --show-only templates/api-deployment.yaml | grep -E "replicas:|image:|memory:"
```

Résultat attendu : `1 chart(s) linted, 0 chart(s) failed`, puis `replicas: 1`, l'image `registry.usine.local/padel365/padel365/api:1.4.0` (adresse d'exemple du chart) et les mémoires `256Mi` / `512Mi`.

`helm template` remplit les templates et affiche les manifestes obtenus, **sans** contacter le cluster. Changez une valeur à la volée :

**Terminal `bootstrap`**

```bash
helm template padel365 . --show-only templates/api-deployment.yaml --set api.replicas=4 | grep replicas:
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Par quelles expressions avez-vous remplacé les trois `???` ?
2. Qu'est devenue l'expression `{{- include "padel365.labels" . | nindent 4 }}` dans le manifeste généré ? Quel intérêt présente ce bloc commun ?
3. Quelle ligne a changé avec `--set api.replicas=4` ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : <code>helm lint</code> échoue, ou le rendu est faux</strong></summary>

* `helm lint` **ne détecte pas** un `???` oublié : `replicas: ???` reste du YAML valide. Vérifiez avec `grep -c "???" templates/api-deployment.yaml`, qui doit afficher `0`.
* `error converting YAML to JSON` : une ligne remplacée n'a plus la bonne indentation. Comparez avec `web-deployment.yaml`.
* `nil pointer evaluating … .Values.api.resource` : faute de frappe dans le chemin de la valeur (`resources` avec un `s`).

</details>

---

## Exercice 3 : Paramétrer les valeurs pour votre cluster

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Plusieurs fichiers `-f` se superposent : le **dernier** l'emporte, clé par clé. On ne modifie jamais le chart pour un cas particulier, on ajoute un fichier de valeurs.

</div>

### Étape 1 : Écrire vos valeurs

`values-dev.yaml` prépare la supervision (Atelier 08) et un Ingress : votre cluster n'a encore ni l'un ni l'autre. Vos valeurs adaptent `dev` à votre cluster :

**Terminal `bootstrap`**

```bash
nano ~/mes-valeurs.yaml
```

```yaml
# Mes valeurs pour le cluster de l'Atelier 00, superposées à values-dev.yaml
api:
  replicas: 2                  # une panne de pod ne coupe plus le service
  image:
    repo: <REGISTRE>/padel365/padel365/api
  metrics:
    serviceMonitor:
      enabled: false           # pas encore de Prometheus : Atelier 08
    prometheusRule:
      enabled: false

web:
  image:
    repo: <REGISTRE>/padel365/padel365/web
  service:
    type: NodePort             # accès depuis le navigateur : http://<IP d'un nœud>:30365
    nodePort: 30365

ingress:
  enabled: false
```

Remplacez les deux `<REGISTRE>` par l'adresse donnée par le formateur.

### Étape 2 : Vérifier la fusion des valeurs

**Terminal `bootstrap`**

```bash
helm template padel365 . -f values-dev.yaml -f ~/mes-valeurs.yaml | grep -E "replicas:|image:|type: NodePort|nodePort:|kind: ServiceMonitor|kind: Ingress"
```

Résultat attendu : `replicas: 2` pour l'API, vos deux images avec le tag `1.4.0`, le Service en `NodePort` sur `30365`, et **aucun** `ServiceMonitor` ni `Ingress`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Vous n'avez pas écrit de `tag` dans `mes-valeurs.yaml`. D'où vient le `1.4.0` des images ?
2. Que se passerait-il si vous inversiez l'ordre : `-f ~/mes-valeurs.yaml -f values-dev.yaml` ?
3. Pourquoi ne pas modifier directement `values.yaml` pour votre cluster ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : le registre demande un mot de passe</strong></summary>

Si le formateur vous indique que le registre est **privé**, Kubernetes doit s'y authentifier pour télécharger les images. Créez le namespace et un secret avec votre jeton GitLab (portée `read_registry`) :

**Terminal `bootstrap`**

```bash
kubectl create namespace padel365-dev
kubectl create secret docker-registry gitlab-registry -n padel365-dev \
  --docker-server=<REGISTRE> --docker-username=<identifiant GitLab> --docker-password=<jeton>
```

puis ajoutez en tête de `~/mes-valeurs.yaml` :

```yaml
imagePullSecrets:
  - name: gitlab-registry
```

</details>

---

## Exercice 4 : Déployer et vérifier

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Helm installe tous les objets en une **release**, versionnée : chaque `upgrade` crée une révision, et `rollback` rejoue une révision précédente de **toute** l'application.
* Kubernetes compare en permanence l'état réel à l'état demandé et **corrige** l'écart.

</div>

### Étape 1 : Installer la release

**Terminal `bootstrap`**

```bash
helm upgrade --install padel365 . -n padel365-dev --create-namespace \
  -f values-dev.yaml -f ~/mes-valeurs.yaml
kubectl get pods -n padel365-dev -o wide --watch
```

Attendez que les 4 pods soient `Running` et `READY 1/1` (une à deux minutes : l'API attend la base), puis `Ctrl+C`.

<details class="tip" markdown>
<summary><strong>Indice : un pod ne démarre pas</strong></summary>

* `ErrImagePull` / `ImagePullBackOff` : `kubectl describe pod -n padel365-dev <pod>` affiche la raison. `not found` : adresse du registre ou tag erronés dans `~/mes-valeurs.yaml`. `unauthorized` : registre privé, suivez l'indice de l'exercice 3.
* `padel365-db-0` reste `Pending` : `kubectl get pvc -n padel365-dev` ; le volume attend la StorageClass `local-path` de l'Atelier 00 (`kubectl get storageclass`).
* `padel365-api` redémarre (`RESTARTS` > 0) au début : normal tant que la base n'est pas prête ; sinon, `kubectl logs -n padel365-dev deploy/padel365-api`.

</details>

### Étape 2 : Vérifier la version servie

**Terminal `bootstrap`**

```bash
helm list -n padel365-dev
kubectl get svc -n padel365-dev
kubectl port-forward -n padel365-dev svc/padel365-web 8080:80 >/dev/null &
sleep 2
curl -s localhost:8080/api/version; echo
curl -s localhost:8080/api/classement | head -c 200; echo
```

Le `port-forward` reste actif en arrière-plan : il resservira à l'étape 4.

Résultat attendu : `{"application":"padel365-api","version":"1.4.0","commit":"1.4.0"}`, puis le début du classement (8 joueurs de démonstration).

Pour l'ouvrir dans votre navigateur : `http://<IP publique d'un nœud>:30365`. Les IP publiques des nœuds s'affichent avec la commande de l'étape 2 de l'exercice 3 de l'Atelier 00. Si le réseau de votre entreprise bloque les NodePorts, utilisez le secours par le port 80 de l'Atelier 00 (étape 3 de son exercice 3) avec la fin de commande `-n padel365-dev svc/padel365-web 80:80`.

### Étape 3 : Supprimer un pod de l'API

Ouvrez un **deuxième** terminal `bootstrap` (nouvel onglet CloudShell, puis `ssh bootstrap`) et laissez-y tourner :

**Terminal `bootstrap`** (deuxième terminal)

```bash
kubectl get pods -n padel365-dev -l app=padel365-api -o wide --watch
```

Dans le premier terminal, supprimez **un** des deux pods de l'API :

**Terminal `bootstrap`**

```bash
kubectl delete -n padel365-dev --wait=false $(kubectl get pod -n padel365-dev -l app=padel365-api -o name | head -1)
kubectl get deploy,rs -n padel365-dev -l app=padel365-api
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Que montre le deuxième terminal juste après la suppression ? Qui a recréé le pod manquant : le Deployment ou le ReplicaSet ?
2. Sur quels nœuds tournent les deux répliques ? Kubernetes garantit-il qu'elles soient sur deux nœuds différents ?
3. Avec Docker Compose sur un seul hôte (Atelier 02), que se serait-il passé si ce conteneur s'était arrêté ? Et si l'hôte s'était arrêté ?

</div>

### Étape 4 : Subir une livraison défectueuse

Une nouvelle version de l'API est livrée avec une étiquette d'image erronée. `--reuse-values` garde toutes les valeurs de la révision en cours et n'en change qu'une :

**Terminal `bootstrap`**

```bash
helm upgrade padel365 . -n padel365-dev --reuse-values --set api.image.tag=1.4.1-introuvable
helm history padel365 -n padel365-dev
kubectl get pods -n padel365-dev -l app=padel365-api
curl -s localhost:8080/api/version; echo
```

Si la dernière commande ne répond pas, le `port-forward` de l'étape 2 s'est arrêté : relancez ses lignes `kubectl port-forward … &` et `sleep 2`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel statut prend le nouveau pod de l'API ? Les deux anciens pods tournent-ils toujours ? Padel365 répond-il encore ?
2. Avec 2 répliques, la stratégie de mise à jour par défaut d'un Deployment (`maxUnavailable: 25%`, arrondi à l'entier inférieur) autorise combien de pods indisponibles ? Qu'en concluez-vous ?
3. `helm history` marque la révision 2 `deployed`, alors qu'un pod est en erreur. Que vérifie Helm, et que ne vérifie-t-il pas, sans option supplémentaire ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : faire attendre Helm</strong></summary>

Par défaut, `helm upgrade` rend la main dès que les objets sont acceptés par l'API Server. Avec `--wait --timeout 3m`, il attend que les pods soient prêts et marque la révision `failed` en cas d'échec ; avec `--atomic`, il revient même automatiquement à la révision précédente. C'est ce qu'on utilisera dans un pipeline.

</details>

### Étape 5 : Revenir à la version saine

**Terminal `bootstrap`**

```bash
helm rollback padel365 1 -n padel365-dev
helm history padel365 -n padel365-dev
kubectl get pods -n padel365-dev -l app=padel365-api
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel numéro porte la révision créée par le retour arrière ? Quelle révision reproduit-elle ?
2. Quelle commande `kubectl` confirme que les pods de l'API utilisent de nouveau l'image en `1.4.0` ?

</div>

### Étape 6 : Ce que coûte le déploiement

**Terminal `bootstrap`**

```bash
kubectl get pods -n padel365-dev -o custom-columns='POD:.metadata.name,CPU:.spec.containers[0].resources.requests.cpu,MEMOIRE:.spec.containers[0].resources.requests.memory'
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de mémoire Padel365 **réserve**-t-il au total sur le cluster ?
2. Avec `values-prod.yaml` (API : 3 répliques à `384Mi`, frontend : 2 répliques), combien réserverait-il ? (La base reste à `256Mi`.)
3. Un nœud `t3.large` a 8 Gio de mémoire. Pourquoi des `requests` trop généreuses augmentent-elles la facture, même si l'application consomme peu ?

</div>

### Étape 7 : Désinstaller la release

À l'Atelier 06, c'est **Argo CD** qui déploiera Padel365 dans `padel365-dev`. Libérez le namespace :

**Terminal `bootstrap`**

```bash
kill %1 2>/dev/null
helm uninstall padel365 -n padel365-dev
kubectl get all,pvc -n padel365-dev
kubectl delete namespace padel365-dev
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quels objets `helm uninstall` a-t-il supprimés ? Comment Helm savait-il lesquels supprimer ?
2. Quel objet reste après `helm uninstall` (`kubectl get all,pvc`) ? Pourquoi Helm ne l'a-t-il pas supprimé ?

</div>

---

## À retenir

* Un **Deployment** maintient N répliques identiques via un ReplicaSet qui recrée tout pod disparu ; un **Service** leur donne une adresse stable ; un **StatefulSet** garde à la base son identité et son volume.
* Un **chart** Helm = des templates + des **values** : le même chart sert pour `dev` et la production, seules les valeurs changent ; plusieurs `-f` se superposent, le dernier l'emporte.
* `helm template` et `helm lint` vérifient le rendu **sans** toucher au cluster ; `helm upgrade --install` crée ou met à jour une **release** versionnée.
* Une livraison défectueuse ne coupe pas le service grâce au **rolling update** ; `helm rollback` rejoue une révision saine de **toute** l'application. `--wait` / `--atomic` font vérifier la santé par Helm.
* Les **requests** réservent de la place sur les nœuds : ce sont elles qui remplissent le cluster, donc la facture.

Padel365 tourne désormais sur un cluster qui se répare tout seul. Reste un geste manuel à chaque version : construire les images, lancer les tests et pousser dans le registre à la main. L'Atelier 04 le confie à un **pipeline Jenkins**.

---

## Critères de Validation (Checklist)

- [ ] `grep -c "???" templates/api-deployment.yaml` affiche `0`, et `helm lint .` affiche `0 chart(s) failed`.
- [ ] `helm template padel365 . -f values-dev.yaml -f ~/mes-valeurs.yaml` ne contient ni `ServiceMonitor` ni `Ingress`.
- [ ] Avant la désinstallation, `helm list -n padel365-dev` affichait la release `padel365` à l'état `deployed`.
- [ ] Avant la désinstallation, `kubectl get pods -n padel365-dev` montrait 2 pods `padel365-api`, 1 `padel365-web`, 1 `padel365-db-0`, tous `Running` et `1/1`.
- [ ] `curl -s localhost:8080/api/version` (avec le `port-forward` de l'étape 2) renvoie la version `1.4.0`.
- [ ] Après la livraison défectueuse, `helm rollback` a rétabli l'image `1.4.0` ; `helm history` affichait 3 révisions.
- [ ] La release est désinstallée et le namespace `padel365-dev` supprimé.
- [ ] Vous savez expliquer qui recrée un pod supprimé, et pourquoi les `requests` pèsent sur le coût du cluster.
