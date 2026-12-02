package fr.padel365.match;

import fr.padel365.commun.RegleMetierException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ScoreTest {

    @Test
    void victoire_en_deux_sets() {
        assertThat(Score.lire("6-4 6-3").gagnant()).isEqualTo(Equipe.A);
    }

    @Test
    void victoire_en_trois_sets_avec_tie_break() {
        Score score = Score.lire("6-7 6-4 3-6");
        assertThat(score.gagnant()).isEqualTo(Equipe.B);
        assertThat(score.toString()).isEqualTo("6-7 6-4 3-6");
    }

    @Test
    void espaces_en_trop_toleres() {
        assertThat(Score.lire("  7-5 6-2 ").toString()).isEqualTo("7-5 6-2");
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "",            // vide
            "6-4",         // un seul set
            "6-5 6-4",     // set impossible (6-5)
            "8-6 6-4",     // set impossible (8-6)
            "6-4 4-6",     // aucune équipe à 2 sets
            "6-4 6-4 6-4", // un troisième set après la fin du match
            "6/4 6/3"      // mauvais séparateur
    })
    void scores_refuses(String texte) {
        assertThatThrownBy(() -> Score.lire(texte)).isInstanceOf(RegleMetierException.class);
    }
}
