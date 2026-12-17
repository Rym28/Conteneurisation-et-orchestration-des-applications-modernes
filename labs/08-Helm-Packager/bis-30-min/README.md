# Atelier 08bis : Helm et sidecar (version 30 min)

### Objectifs Pédagogiques :
* **Lire** un chart Helm et **rendre** ses manifestes sans rien installer.
* **Installer** Padel365 avec Helm, la **mettre à jour**, puis **revenir en arrière**.
* **Installer** le même chart en `prod`, en ne changeant **que les valeurs**.
* **Ajouter** un conteneur *sidecar* au pod web.

**Durée : 30 minutes** · Étape 0 (2 min) · Exercice 1 (4 min) · Exercice 2 (8 min) · Exercice 3 (6 min) · Exercice 4 (6 min) · Exercice 5 (4 min)

Mêmes objectifs que l'[Atelier 08](../README.md), en plus court : faites l'un **ou** l'autre, selon la consigne du formateur.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** `bootstrap` et le cluster de l'[Atelier 00](../../00-Installation-Cluster-CloudShell/README.md).
* **Votre jeton GitLab**, comme à l'Atelier 06.
* **Ateliers 06 et 07 :** pas obligatoires. `atelier 08` libère le cluster.
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer.

</div>

```text
charts/padel365/   (le modèle)            + vos valeurs          ──► helm install ──► release « padel365 »
├── Chart.yaml       nom, version           valeurs-formation.yaml                    révision 1, 2, 3…
├── values.yaml      valeurs par défaut     values-prod.yaml (prod)
└── templates/       manifestes à trous {{ }}
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* **Une étape = un bloc** : copiez tout le bloc dans le terminal (`Ctrl+Maj+V` pour coller), puis lisez le résultat attendu juste en dessous.
* Une seule question par exercice ; la réponse est repliée juste après.
* Pour repartir de zéro à tout moment, relancez `atelier 08`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap` (2 min)

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare l'atelier (Padel365 à jour, cluster libre)
atelier 08
# Votre identifiant GitLab, puis votre jeton (rien ne s'affiche pendant la saisie du jeton)
read -rp "Identifiant GitLab : " IDENT
read -rsp "Jeton GitLab : " JETON; echo
```

---

## Exercice 1 : Lire un chart (4 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un **chart** est un modèle de manifestes avec des trous `{{ .Values.… }}` ; les **valeurs** remplissent les trous.
* `helm template` montre ce qui sera envoyé au cluster, **sans rien installer**.

</div>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Les fichiers du chart
find charts/padel365 -type f
# Le gabarit des Services : repérez les {{ .Values... }}
cat charts/padel365/templates/services.yaml
# Le rendu, avec une valeur changée : le Service web devient NodePort
helm template essai charts/padel365 --show-only templates/services.yaml --set web.service.type=NodePort
```

**Résultat attendu :** dans le rendu, plus aucun `{{ }}` : le Service `padel365-web` a `type: NodePort`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans le rendu, qu'est devenu `{{ .Values.web.service.type }}` ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

`NodePort` : la valeur donnée par `--set`. Sans `--set`, Helm prend celle de `values.yaml`. Le chart ne change pas, seules les valeurs changent.

</details>

---

## Exercice 2 : Installer en `dev` (8 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Vos réglages vont dans **votre** fichier de valeurs ; le chart, lui, ne change pas.
* `helm install` crée une **release** : un nom, un namespace, une révision.

</div>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Votre fichier de valeurs ($REGISTRE est remplacé par l'adresse de votre registre) ; tout le bloc, jusqu'à FIN
cat > ~/valeurs-formation.yaml <<FIN
imagePullSecrets: [{ name: gitlab-registry }]          # le secret d'accès au registre, créé juste après
api:
  image: { repo: $REGISTRE/padel365/padel365/api }      # l'image de l'API
web:
  image: { repo: $REGISTRE/padel365/padel365/web }      # l'image du frontend
  service: { type: NodePort, nodePort: 30365 }          # ouvert sur les nœuds, port 30365
FIN
# Le namespace de dev et son secret d'accès au registre
kubectl create namespace padel365-dev
kubectl create secret docker-registry gitlab-registry -n padel365-dev --docker-server=$REGISTRE --docker-username="$IDENT" --docker-password="$JETON"
# Installe la release « padel365 » et attend que tout soit prêt (2 à 3 minutes)
helm install padel365 charts/padel365 -n padel365-dev -f ~/valeurs-formation.yaml --wait --timeout 5m
# La release, puis l'adresse à ouvrir dans votre navigateur
helm list -n padel365-dev
echo http://$HOTE:30365
```

**Résultat attendu :** la release `padel365` en `deployed`, révision 1, et Padel365 dans votre navigateur.

![Padel365 installée par Helm dans padel365-dev, ouverte sur le NodePort 30365](img/atelier08-navigateur-dev.png)

<details class="tip" markdown>
<summary><strong>Indice : l'installation échoue ou dépasse le délai</strong></summary>

* `kubectl get pods -n padel365-dev` : `ImagePullBackOff` = jeton ou identifiant faux. Relancez les deux `read` de l'étape 0, puis `kubectl delete secret gitlab-registry -n padel365-dev`, la commande `kubectl create secret` et `helm upgrade --install` (mêmes options que `helm install`).
* `port is already allocated` : un essai précédent utilise encore `30365`. Relancez `atelier 08`, puis cet exercice.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Aux Ateliers 06 et 07, il fallait plusieurs manifestes, des `sed` et des `patch`. Combien de commandes `helm` cette fois pour installer toute l'application ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Une seule : `helm install`. Le chart contient tous les manifestes ; votre fichier de valeurs, tous vos réglages.

</details>

---

## Exercice 3 : Mettre à jour et revenir en arrière (6 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Chaque `helm upgrade` crée une **révision** ; `helm rollback` revient à une révision précédente, **toute l'application d'un coup**.

</div>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Mise à jour : l'API passe en 1.4.1, avec 2 répliques
helm upgrade padel365 charts/padel365 -n padel365-dev -f ~/valeurs-formation.yaml --wait --set api.image.tag=1.4.1 --set api.replicas=2
kubectl get deploy padel365-api -n padel365-dev -o wide
# Retour à la révision 1
helm rollback padel365 1 -n padel365-dev --wait
kubectl get deploy padel365-api -n padel365-dev -o wide
# L'historique : trois révisions
helm history padel365 -n padel365-dev
```

**Résultat attendu :** après la mise à jour, `2/2` et l'image `api:1.4.1` ; après le retour arrière, de nouveau 1 réplique et l'image d'origine. L'historique montre 3 révisions : installation, mise à jour, retour arrière.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Le retour arrière a-t-il effacé la révision 2, ou en a-t-il créé une nouvelle ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Il en a créé une nouvelle, la révision 3, qui reprend le contenu de la révision 1. L'historique garde tout : on sait ce qui a été livré, et quand.

</details>

---

## Exercice 4 : Le même chart en `prod` (6 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un environnement = un namespace + des **fichiers de valeurs empilés** ; le dernier `-f` l'emporte.
* En production, le mot de passe n'est **jamais écrit dans Git** : il est fourni à l'installation.

</div>

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Ce que la production change
cat charts/padel365/values-prod.yaml
# Le namespace de prod et son secret d'accès au registre
kubectl create namespace padel365-prod
kubectl create secret docker-registry gitlab-registry -n padel365-prod --docker-server=$REGISTRE --docker-username="$IDENT" --docker-password="$JETON"
# Vos valeurs, puis celles de prod, puis le port de prod (30366) ; mot de passe tiré au hasard (3 minutes environ)
helm install padel365 charts/padel365 -n padel365-prod --wait --timeout 6m \
  -f ~/valeurs-formation.yaml \
  -f charts/padel365/values-prod.yaml \
  -f ~/labs/08-Helm-Packager/fichiers/prod-formation.yaml \
  --set db.password=$(openssl rand -base64 18)
# Les Deployments : dev, puis prod
kubectl get deploy -n padel365-dev
kubectl get deploy -n padel365-prod
```

**Résultat attendu :** le même chart, deux installations : en `prod`, plus de répliques qu'en `dev`.

<details class="tip" markdown>
<summary><strong>Indice : nouveau terminal depuis l'exercice 2</strong></summary>

`IDENT` et `JETON` sont vides : relancez d'abord les deux `read` de l'étape 0.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Entre `dev` et `prod`, qu'est-ce qui a changé : le chart, les images, ou les valeurs ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Seulement les **valeurs** (`values-prod.yaml`, le port, le mot de passe). Le chart et les images sont les mêmes : ce qui a été testé en `dev` part tel quel en `prod`.

</details>

---

## Exercice 5 : Un sidecar dans le pod web (4 min)

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un pod peut contenir **plusieurs conteneurs**, qui partagent la même adresse réseau (`localhost`).
* C'est le motif **sidecar** : un conteneur d'appoint (proxy, journaux, sonde) à côté de l'application, sans la modifier.

</div>

On ajoute au pod web de `dev` un conteneur `sonde` qui interroge nginx toutes les 5 secondes, **par `localhost`**.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Le conteneur à ajouter, complété : nom « sonde », hôte « localhost »
sed 's/name: ???/name: sonde/; s/???:8080/localhost:8080/' ~/labs/08-Helm-Packager/fichiers/sonde.yaml > ~/sonde.yaml
cat ~/sonde.yaml
# Ajoute ce second conteneur au pod web, attend le redémarrage
kubectl patch deploy padel365-web -n padel365-dev --patch-file ~/sonde.yaml
kubectl rollout status deploy/padel365-web -n padel365-dev
# READY 2/2 : deux conteneurs dans le pod web ; puis les journaux de la sonde
kubectl get pods -n padel365-dev
kubectl logs -n padel365-dev deploy/padel365-web -c sonde --tail=3
```

**Résultat attendu :** le pod web en `2/2`, et la sonde affiche `healthz 200`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. La sonde joint nginx par `localhost`. Qu'est-ce que cela montre sur les conteneurs d'un même pod ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Ils partagent la même adresse réseau : pour la sonde, nginx est « sur la même machine ». Un *service mesh* (Istio) utilise ce motif : il ajoute un proxy sidecar dans chaque pod.

</details>

**À faire :** libérez le cluster.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Désinstalle les deux releases, puis supprime leurs namespaces
helm uninstall padel365 -n padel365-prod
helm uninstall padel365 -n padel365-dev
kubectl delete namespace padel365-prod padel365-dev
```

---

## À retenir

* Un **chart** = des gabarits + des valeurs ; une **release** = une installation, avec un historique de révisions.
* `helm template` montre le résultat **avant** d'installer.
* `helm upgrade` et `helm rollback` versionnent **toute** l'application.
* Un environnement = le même chart + d'autres **valeurs** ; les secrets de prod ne sont jamais dans Git.
* Un **sidecar** ajoute une fonction au pod sans toucher à l'application.

---

## Critères de Validation (Checklist)

- [ ] Le rendu de `helm template` affichait `type: NodePort`.
- [ ] Padel365, installée par `helm install`, s'ouvrait sur `http://<HOTE>:30365`.
- [ ] `helm history` montrait 3 révisions.
- [ ] La release `prod` tournait avec plus de répliques que `dev`.
- [ ] Le pod web affichait `2/2` et la sonde `healthz 200`.

---

👉 Rendez-vous à l'[Atelier 09 : Migrer une application web vers des conteneurs (AWS Academy)](../../09-Migrer-Docker-AWS-Academy/README.md).
