package fr.padel365.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Réglages réservés aux démonstrations de la formation (chapitre 9).
 * Valeurs par défaut neutres : aucune latence, aucune erreur.
 *
 * @param latenceClassementMs latence artificielle ajoutée au calcul du classement (trace lente à retrouver dans Tempo)
 * @param tauxErreurs         proportion de requêtes /api/classement en erreur 503, entre 0 et 1 (déclenche l'alerte)
 */
@ConfigurationProperties(prefix = "padel365.demo")
public record DemoProperties(long latenceClassementMs, double tauxErreurs) {

    public DemoProperties {
        if (latenceClassementMs < 0) latenceClassementMs = 0;
        if (tauxErreurs < 0) tauxErreurs = 0;
        if (tauxErreurs > 1) tauxErreurs = 1;
    }
}
