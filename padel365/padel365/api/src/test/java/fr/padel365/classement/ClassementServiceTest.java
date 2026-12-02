package fr.padel365.classement;

import fr.padel365.joueur.Joueur;
import fr.padel365.match.Match;
import fr.padel365.match.Score;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class ClassementServiceTest {

    private final ClassementService service = new ClassementService();

    private final Joueur lea = new Joueur(1L, "Léa", "Martin", "Centre", 5);
    private final Joueur hugo = new Joueur(2L, "Hugo", "Bernard", "Arena", 7);
    private final Joueur ines = new Joueur(3L, "Inès", "Dubois", "Arena", 6);
    private final Joueur karim = new Joueur(4L, "Karim", "Haddad", "Bandeja", 5);
    private final Joueur yanis = new Joueur(5L, "Yanis", "Lefèvre", "Centre", 3);

    private Match match(int jour, Joueur a1, Joueur a2, Joueur b1, Joueur b2, String score) {
        return new Match(LocalDate.of(2026, 11, jour), "Centre", a1, a2, b1, b2, Score.lire(score));
    }

    @Test
    void classement_trie_par_points_puis_ratio() {
        // du plus récent au plus ancien
        List<Match> matchs = List.of(
                match(3, lea, karim, hugo, ines, "6-4 6-4"),   // Léa et Karim gagnent
                match(2, lea, hugo, ines, karim, "3-6 2-6"),   // Inès et Karim gagnent
                match(1, lea, ines, hugo, karim, "6-1 6-1"));  // Léa et Inès gagnent

        List<LigneClassement> classement = service.classement(List.of(lea, hugo, ines, karim, yanis), matchs);

        // Inès, Karim, Léa : 2V 1D = 7 pts, 67 % (départagés par le nom) ; Hugo : 3D = 3 pts ; Yanis : 0
        assertThat(classement).extracting(LigneClassement::joueur)
                .containsExactly("Inès Dubois", "Karim Haddad", "Léa Martin", "Hugo Bernard", "Yanis Lefèvre");
        assertThat(classement.get(0).points()).isEqualTo(7);
        assertThat(classement.get(0).ratio()).isEqualTo(67);
        assertThat(classement.get(4).matchs()).isZero();
        assertThat(classement).extracting(LigneClassement::rang).containsExactly(1, 2, 3, 4, 5);
    }}
