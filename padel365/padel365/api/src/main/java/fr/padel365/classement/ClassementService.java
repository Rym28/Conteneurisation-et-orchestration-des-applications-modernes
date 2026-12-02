package fr.padel365.classement;

import fr.padel365.joueur.Joueur;
import fr.padel365.match.Equipe;
import fr.padel365.match.Match;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Calculs purs (sans base de données) : faciles à tester unitairement.
 * Les matchs sont fournis du plus récent au plus ancien.
 */
@Service
public class ClassementService {

    static final int POINTS_VICTOIRE = 3;
    static final int POINTS_DEFAITE = 1;

    public List<LigneClassement> classement(List<Joueur> joueurs, List<Match> matchs) {
        Map<Long, int[]> bilan = new HashMap<>(); // joueurId -> {victoires, défaites}
        joueurs.forEach(j -> bilan.put(j.getId(), new int[2]));
        for (Match m : matchs) {
            for (Equipe e : Equipe.values()) {
                for (Joueur j : m.equipe(e)) {
                    int[] vd = bilan.computeIfAbsent(j.getId(), id -> new int[2]);
                    vd[m.getGagnant() == e ? 0 : 1]++;
                }
            }
        }

        record Brut(Joueur joueur, int v, int d) {
            int points() { return v * POINTS_VICTOIRE + d * POINTS_DEFAITE; }
            int ratio() { return pourcentage(v, v + d); }
        }
        List<Brut> lignes = joueurs.stream()
                .map(j -> new Brut(j, bilan.get(j.getId())[0], bilan.get(j.getId())[1]))
                .sorted(Comparator.comparingInt(Brut::points).reversed()
                        .thenComparing(Comparator.comparingInt(Brut::ratio).reversed())
                        .thenComparing(b -> b.joueur().getNom()))
                .toList();

        List<LigneClassement> resultat = new ArrayList<>();
        for (int i = 0; i < lignes.size(); i++) {
            Brut b = lignes.get(i);
            resultat.add(new LigneClassement(i + 1, b.joueur().getId(), b.joueur().nomComplet(), b.joueur().getClub(),
                    b.v() + b.d(), b.v(), b.d(), b.points(), b.ratio()));
        }
        return resultat;
    }

    static int pourcentage(int partie, int total) {
        return total == 0 ? 0 : Math.round(100f * partie / total);
    }
}
