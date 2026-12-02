# Atelier Docker Compose : Utiliser les Ancres dans un Cas Simple

Dans cet atelier, nous allons mettre en place une configuration Docker Compose pour deux services web simples en utilisant des ancres pour simplifier la configuration.

## Prérequis

- Avoir Docker et Docker Compose installés sur votre machine.

## Scénario

Nous avons deux services web, `web1` et `web2`, qui partagent des configurations communes telles que l'image Docker, les ports exposés, et les réseaux.

### Fichier `docker-compose-simple.yml` sans ancres

```yaml
services:
  web1:
    image: nginx:alpine
    ports:
      - "8081:80"
    networks:
      - webnet

  web2:
    image: nginx:alpine
    ports:
      - "8082:80"
    networks:
      - webnet

networks:
  webnet:
```

### Fichier `docker-compose-ancres.yml` avec ancres

```yaml
x-web-service: &web-service
  image: nginx:alpine
  networks:
    - webnet

services:
  web1:
    <<: *web-service
    ports:
      - "8081:80"

  web2:
    <<: *web-service
    ports:
      - "8082:80"

networks:
  webnet:
```

Dans cet exemple, nous définissons une ancre `web-service` sous la clé spéciale `x-web-service` pour les services `web1` et `web2`, incluant les configurations communes. Nous utilisons ensuite l'opérateur de fusion `<<` pour inclure cette ancre dans les deux services.

## Étapes de l'Atelier

1. **Créer le Fichier de Configuration**

   Créez un fichier nommé `docker-compose-ancres.yml` et copiez-y l'exemple avec les ancres.

2. **Exécuter Docker Compose**

   Utilisez la commande suivante pour lancer vos services :
   ```sh
   docker-compose up -d
   ```

3. **Vérifier le Fonctionnement**

   Utilisez `docker-compose ps` pour vérifier que vos services sont bien en cours d'exécution. Vous devriez voir les services `web1` et `web2` exposés sur les ports 8081 et 8082 respectivement.

## Avantages des Ancres

- **Réduction de la Redondance** : Évite la répétition de blocs de configuration similaires.
- **Maintenance Simplifiée** : Les modifications apportées à l'ancre se répercutent automatiquement sur tous les services qui l'utilisent.
- **Clarté et Lisibilité** : Rendre le fichier `docker-compose.yml` plus compact et plus facile à lire.

## Conclusion

L'utilisation des ancres dans Docker Compose permet de maintenir des configurations propres et efficaces, même dans des scénarios simples avec quelques services partageant des configurations similaires. Expérimentez avec des ancres pour optimiser vos propres fichiers de configuration Docker Compose.

---

N'hésitez pas à adapter cet atelier en fonction de vos besoins spécifiques et à explorer davantage les fonctionnalités avancées de Docker Compose.
