package fr.padel365.commun;

/** Levée quand une demande viole une règle métier (ex. un joueur présent dans les deux équipes) : HTTP 422. */
public class RegleMetierException extends RuntimeException {

    public RegleMetierException(String message) {
        super(message);
    }
}
