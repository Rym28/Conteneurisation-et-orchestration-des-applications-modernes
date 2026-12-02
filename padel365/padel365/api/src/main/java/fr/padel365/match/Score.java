package fr.padel365.match;

import fr.padel365.commun.RegleMetierException;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

/**
 * Score d'un match au format « 6-4 3-6 7-5 » : jeux de l'équipe A puis de l'équipe B, set par set.
 * Un match se joue en 2 sets gagnants : 2 ou 3 sets, le vainqueur gagne 2 sets.
 */
public record Score(List<int[]> sets) {

    public static final String FORMAT = "^\\d{1,2}-\\d{1,2}( \\d{1,2}-\\d{1,2}){1,2}$";
    private static final Pattern MOTIF = Pattern.compile(FORMAT);

    public static Score lire(String texte) {
        if (texte == null || !MOTIF.matcher(texte.trim()).matches()) {
            throw new RegleMetierException("Score invalide, format attendu : « 6-4 3-6 7-5 »");
        }
        List<int[]> sets = new ArrayList<>();
        for (String set : texte.trim().split(" ")) {
            String[] jeux = set.split("-");
            int a = Integer.parseInt(jeux[0]);
            int b = Integer.parseInt(jeux[1]);
            verifierSet(a, b, set);
            sets.add(new int[] {a, b});
        }
        Score score = new Score(List.copyOf(sets));
        score.gagnant(); // vérifie qu'il y a bien un vainqueur
        return score;
    }

    /** Un set se gagne 6 jeux avec 2 d'écart, 7-5, ou 7-6 au tie-break. */
    private static void verifierSet(int a, int b, String set) {
        int max = Math.max(a, b), min = Math.min(a, b);
        boolean valide = (max == 6 && min <= 4) || (max == 7 && (min == 5 || min == 6));
        if (!valide) {
            throw new RegleMetierException("Set impossible : " + set);
        }
    }

    public Equipe gagnant() {
        int setsA = 0, setsB = 0;
        for (int[] s : sets) {
            if (s[0] > s[1]) setsA++; else setsB++;
            if (setsA == 2 || setsB == 2) {
                if (s != sets.get(sets.size() - 1)) {
                    throw new RegleMetierException("Le match est terminé avant le dernier set");
                }
                return setsA == 2 ? Equipe.A : Equipe.B;
            }
        }
        throw new RegleMetierException("Aucune équipe n'a gagné 2 sets");
    }

    @Override
    public String toString() {
        return String.join(" ", sets.stream().map(s -> s[0] + "-" + s[1]).toList());
    }
}
