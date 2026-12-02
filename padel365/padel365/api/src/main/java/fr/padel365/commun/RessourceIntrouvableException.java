package fr.padel365.commun;

/** Levée quand un joueur ou un match demandé n'existe pas : traduite en HTTP 404. */
public class RessourceIntrouvableException extends RuntimeException {

    public RessourceIntrouvableException(String ressource, Long id) {
        super(ressource + " " + id + " introuvable");
    }
}
