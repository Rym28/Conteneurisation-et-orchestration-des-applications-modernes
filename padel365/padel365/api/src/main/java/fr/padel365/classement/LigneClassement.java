package fr.padel365.classement;

/**
 * Une ligne du classement : 3 points par victoire, 1 point par défaite (le fait de jouer compte).
 *
 * @param ratio pourcentage de victoires, arrondi à l'unité
 */
public record LigneClassement(int rang, Long joueurId, String joueur, String club,
                              int matchs, int victoires, int defaites, int points, int ratio) {}
