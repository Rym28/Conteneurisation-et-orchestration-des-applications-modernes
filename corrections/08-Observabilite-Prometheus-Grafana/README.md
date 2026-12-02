# Corrigé formateur — Atelier 08 : Observabilité avec Prometheus et Grafana

> Confidentiel : à diffuser uniquement en fin d'atelier. Chapitre 9 du programme MG7080, objectif 8. Durée : 45 min (après 20 min de cours).

## Déroulé minuté

| Durée | Séquence |
| :--- | :--- |
| 3 min | Étape 0 : lancement de `kube-prometheus-stack` (ses pods démarrent pendant l'exercice 1), clone de la branche de départ |
| 12 min | Exercice 1 : lecture de la configuration, dépendance Micrometer, construction et publication de l'image (3 à 4 min de build) |
| 15 min | Exercice 2 : secret du registre, déploiement Helm, `/actuator/prometheus`, `ServiceMonitor`, cible **up**, charge `k6`, requêtes PromQL |
| 13 min | Exercice 3 : import du tableau RED, panne simulée et alerte `Pending`, panneau personnel |
| 2 min | Nettoyage, « À retenir », transition vers le chapitre 10 |

Si le temps manque : sauter l'étape 3 de l'exercice 2 (lecture du `ServiceMonitor`, à commenter à l'oral) et réduire l'exercice 3 à l'import et à l'alerte.

## Ce que le stagiaire doit trouver

Le stagiaire écrit lui-même ; aider en renvoyant à l'indice suivant, jamais à la solution.

* **Branche de départ** : supprimer aussi `charts/padel365/templates/monitoring.yaml`, qui contient la solution.
* Solutions : [solution/](solution/) (ServiceMonitor, alerte, requêtes). Validées par schéma et par `promtool`, pas sur un cluster.
* Application : `kubectl apply -n padel365-dev -f ~/servicemonitor.yaml`, puis `~/alerte.yaml`.

## Préparation (avant la session)

### Branche `pratique-9.1-depart`

À créer à partir de `main` (après le commit `.gitattributes`), puis protéger comme les autres branches de départ :

1. Dans `api/pom.xml`, supprimer le bloc :

    ```xml
        <dependency>
          <groupId>io.micrometer</groupId>
          <artifactId>micrometer-registry-prometheus</artifactId>
        </dependency>
    ```

    Rien d'autre : le commentaire `<!-- Observabilité … -->` et `spring-boot-starter-actuator` restent. Vérifié : sans cette dépendance, l'API compile et ses 13 tests passent (le compteur de `MatchService` s'enregistre dans le registre Micrometer interne).

2. Ne pas toucher à `values-dev.yaml` : l'énoncé active le `ServiceMonitor` et la `PrometheusRule` par `--set`, sans passer par ce fichier.

Commit : `chore: préparer la pratique 9.1`.

### Usine et cluster

* **Registre :** l'énoncé utilise `<registre>/padel365/padel365/api` avec le tag `metriques-<prenom>`, le même dépôt d'images que le pipeline Jenkins. Communiquer l'adresse exacte du registre de l'usine, et vérifier qu'un compte **Developer** peut y pousser avec un jeton `write_registry`.
* **Certificat du registre :** les nœuds du cluster (containerd) et Docker sur `bootstrap` doivent faire confiance au certificat HTTPS de l'usine. Avec un certificat public (Let's Encrypt), rien à faire. Avec un certificat interne, il faut le déclarer à containerd sur les 3 nœuds et à Docker sur `bootstrap` : à éviter.
* **Pile de supervision :** installée par chaque stagiaire dans **son** cluster (étape 0). Chart `kube-prometheus-stack` **94.4.0** (Prometheus v3.16, Grafana 13.3.2, opérateur v0.95.2), compatible Kubernetes ≥ 1.25. Rendu vérifié avec `helm template` : Services `kube-prometheus-stack-grafana` (NodePort 30300) et `kube-prometheus-stack-prometheus` (NodePort 30090), sélecteur `release: kube-prometheus-stack`, Alertmanager absent.
* **Démonstration OpenTelemetry** (encadré « Pour aller plus loin ») : un OpenTelemetry Collector (`otel-collector:4318`) et Grafana Tempo sur le cluster du formateur, puis `--set api.otel.enabled=true` et `--set api.demo.latenceClassementMs=2000`.

## Réponses attendues

**Exercice 1, étape 1**
1. `health`, `info` et `prometheus` (`management.endpoints.web.exposure.include`).
2. `application=padel365-api` sur toutes les métriques (`management.metrics.tags`). Elle filtre les requêtes PromQL et les tableaux de bord sur cette application quand plusieurs applications partagent le même Prometheus.
3. Le compteur `padel365.matchs.enregistres`, exposé sous le nom `padel365_matchs_enregistres_total`. Il est incrémenté après chaque enregistrement réussi d'un match (`MatchService.enregistrer`).

**Exercice 2, étape 3**
1. Par les étiquettes du Service (`selector.matchLabels: app: padel365-api`) et le **nom** du port (`port: http`) ; chemin `/actuator/prometheus`, toutes les 15 s.
2. Prometheus l'ignorerait : la pile ne retient que les `ServiceMonitor` portant `release: kube-prometheus-stack` (`serviceMonitorSelector`). La cible n'apparaîtrait pas dans `/targets`.
3. La collecte voyage avec l'application : le même chart la crée dans chaque environnement (`dev`, `prod`), elle est relue en Merge Request, et l'équipe applicative n'a pas besoin des droits sur la configuration de Prometheus.

**Exercice 2, étape 5**
1. C'est un **compteur** : il ne fait qu'augmenter depuis le démarrage du pod. Sa valeur brute ne dit rien ; c'est sa vitesse d'augmentation (`rate`) qui donne un débit en requêtes par seconde.
2. La fenêtre de calcul : le débit moyen sur la dernière minute.
3. Dépend de la charge ; en général `/api/classement`, qui calcule le classement de tous les joueurs. Le p95 montre ce que vit 1 utilisateur sur 20 ; une moyenne masque les requêtes lentes derrière une majorité de requêtes rapides.

**Exercice 3, étape 1**
1. **R** : « Rate : requêtes par seconde » ; **E** : « Errors : taux de réponses 5xx » ; **D** : « Duration : latence p95 ». Mémoire JVM et CPU sont des indicateurs de **saturation** (méthode USE).
2. Oui : 3 matchs. `samedi-soir.js` ne fait que des `GET` : il n'en ajoute aucun. Le compteur repart à 0 si le pod redémarre (d'où `increase` à l'étape 3, qui gère les remises à zéro).

**Exercice 3, étape 2**
1. Après **10 minutes** de condition vraie (`for: 10m`) : on ne réveille pas l'astreinte pour un pic de quelques secondes. Le seuil est de 5 % d'erreurs sur 5 minutes.
2. Par les utilisateurs, comme le samedi soir du contexte métier : c'est ce que l'atelier corrige.

**Exercice 3, étape 3**
1. Le compteur brut donne le cumul depuis le démarrage ; `increase(…[5m])` donne le nombre de matchs enregistrés pendant les 5 dernières minutes, en compensant les redémarrages du pod.
2. Exporter le JSON du tableau de bord et le versionner dans `monitoring/` par une Merge Request, comme le tableau RED ; idéalement, le faire provisionner automatiquement (ConfigMap lue par Grafana).

## Points de vigilance

* **Mémoire du cluster :** la pile ajoute environ 1 à 1,5 Gio de pods (Prometheus, Grafana, opérateur, kube-state-metrics, node-exporter). Sur des nœuds `t3.medium`, ça tient ; si des pods restent `Pending`, vérifier avec `kubectl describe pod` et supprimer les déploiements des ateliers précédents.
* **Ports 30300 / 30090 :** déjà pris si une ancienne supervision (formation Kubernetes) est installée sur le cluster ; l'indice de l'étape 0 traite le cas.
* **`port-forward` :** il suit un **pod**, pas le Service. Après le `helm upgrade` de la panne simulée, le pod est remplacé et le tunnel meurt : l'énoncé le relance. Même symptôme si l'API redémarre pour une autre raison.
* **`k6` en arrière-plan :** ses résultats sont dans `/tmp/k6.log` et `/tmp/k6-erreurs.log`. Une fin anticipée (tunnel coupé) se lit dans ces fichiers.
* **Alerte `Pending` :** il faut une minute ou deux de taux d'erreurs au-dessus de 5 % (fenêtre de 5 minutes, évaluation toutes les 30 s). Les stagiaires ne verront pas `Firing` dans le temps imparti : le dire, c'est le sujet de la question.
* **Variable `Namespace` du tableau RED :** elle est vide tant que Prometheus n'a collecté aucune requête HTTP de l'API ; lancer la charge avant d'ouvrir Grafana.
* **Titre du panneau (étape 3, point 5) :** l'emplacement exact du champ de titre dans le volet de droite de Grafana 13 n'a pas été vérifié ; le montrer une fois au vidéoprojecteur.
