package fr.padel365.match;

import fr.padel365.joueur.JoueurDto;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PastOrPresent;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.List;

/** Représentations JSON d'un match. */
public final class MatchDto {

    private MatchDto() {}

    public record Creation(
            @NotNull @PastOrPresent LocalDate joueLe,
            @Size(max = 80) String lieu,
            @NotNull Long joueurA1, @NotNull Long joueurA2,
            @NotNull Long joueurB1, @NotNull Long joueurB2,
            @NotNull @Pattern(regexp = Score.FORMAT, message = "format attendu : « 6-4 3-6 7-5 »") String score) {}

    public record Vue(Long id, LocalDate joueLe, String lieu,
                      List<JoueurDto.Vue> equipeA, List<JoueurDto.Vue> equipeB,
                      String score, Equipe gagnant) {
        public static Vue de(Match m) {
            return new Vue(m.getId(), m.getJoueLe(), m.getLieu(),
                    m.equipe(Equipe.A).stream().map(JoueurDto.Vue::de).toList(),
                    m.equipe(Equipe.B).stream().map(JoueurDto.Vue::de).toList(),
                    m.getScore(), m.getGagnant());
        }
    }
}
