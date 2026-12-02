# Corrigé formateur — Atelier 07 : DevSecOps

> Confidentiel. Chapitre 8 du programme MG7080, objectif 7. Durée : 45 min.

## Déroulé minuté

| Durée | Séquence |
| :--- | :--- |
| 5 min | Étape 0 (le build tourne pendant les consignes) |
| 10 min | Exercice 1 : SonarQube |
| 12 min | Exercice 2 : Trivy et correction |
| 13 min | Exercice 3 : SBOM et Cosign |
| 5 min | Exercice 4 et débrief |

Si l'analyse Maven traîne, passer à l'exercice 2 et lire SonarQube ensuite.

## Ce que le stagiaire doit trouver

Le stagiaire écrit lui-même ; aider en renvoyant à l'indice suivant, jamais à la solution.

* Scan : `trivy image --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 $IMAGE`.
* Secrets : `trivy fs --scanners secret --offline-scan --exit-code 1 .` (une fausse clé `AKIA…` est détectée, code 1 : vérifié).
* SBOM : `trivy image --format cyclonedx -o sbom.cdx.json $IMAGE` ; `jq '.components | length' sbom.cdx.json` ; `jq -r '.components[] | select(.name=="commons-text") | .version' sbom.cdx.json`.
* Vérification : `cosign verify --key cosign.pub --insecure-ignore-tlog=true $REF`.
* L'étape `Scan` attendue est celle du `Jenkinsfile` de `main`.

## Préparation

1. Branche `pratique-8.1-depart`, à partir de `main` : ajouter dans `api/pom.xml`, avant le commentaire des tests unitaires, la dépendance ci-dessous, et retirer du `Jenkinsfile` les étapes Qualité, Quality Gate, Scan, SBOM et signature.

```xml
    <dependency>
      <groupId>org.apache.commons</groupId>
      <artifactId>commons-text</artifactId>
      <version>1.9</version>
    </dependency>
```

2. SonarQube : créer un jeton d'analyse global (*Global Analysis Token*) pour la session, avec le droit de créer des projets.
3. **La veille, rescanner `main`** : les bases de vulnérabilités changent chaque jour. Le 2 décembre 2026, `main` (Spring Boot 4.0.10, Nginx 1.31) était à 0 HIGH/CRITICAL corrigeable. Auparavant, Spring Boot 4.0.1 en comptait 55 et l'image web 105 : le pipeline ne pouvait pas passer.
4. Maven Central limite les requêtes par adresse IP (429 observés) : prévoir un cache ou un miroir pour toute la salle.

## Réponses

**Exercice 1** : 1 et 2, selon l'analyse du jour. 3. Non : SonarQube Community analyse le code, pas les failles connues des dépendances.

**Exercice 2** : 1. `commons-text`, CVE-2022-42889, CRITICAL (exécution de code à distance). 2. 1.9 ; corrigée en 1.10.0. 3. Il arrête le pipeline : l'image n'est jamais publiée.

**Exercice 3** : 1. Tag : `no signatures found`, il désigne désormais une autre empreinte. Empreinte : signature valide. 2. Non, elle garantit l'origine et l'intégrité. 3. Interroger les SBOM de toutes les images.

**Exercice 4** : 1. Qualité, Quality Gate, Images, Scan, Publier, SBOM et signature ; une image vulnérable ne doit pas atteindre le registre. 2. `waitForQualityGate abortPipeline: true`. 3. Du magasin de credentials Jenkins (`cosign-key`, `cosign-pass`).

## Testé

Trivy 0.76.2, Cosign 3.1.4 (versions d'`outils-devops.sh`), registre local : scan vulnérable (code 1, une seule CRITICAL) puis à jour (code 0), SBOM CycloneDX, signature, attestation, vérification, refus après remplacement du tag (code 10).

**Non testé** : registre GitLab de l'usine, pipeline Jenkins complet, analyse SonarQube menée à son terme (Maven Central limitait le poste de test).

## Modifications de Padel365

* `api/pom.xml` : Spring Boot 4.0.1 → 4.0.10 (13 tests passent) ; `apk upgrade` dans les deux Dockerfile ; Nginx 1.28 → 1.31, `USER 101` explicite.
* `Jenkinsfile` : `trivy fs` limité aux secrets et hors ligne ; `trivy config` sur les seuls Dockerfile (le chart n'a pas `readOnlyRootFilesystem` et échouait) ; Cosign sans journal public.
