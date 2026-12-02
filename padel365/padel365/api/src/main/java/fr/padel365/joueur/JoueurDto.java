package fr.padel365.joueur;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Représentations JSON d'un joueur. */
public final class JoueurDto {

    private JoueurDto() {}

    public record Creation(
            @NotBlank @Size(max = 60) String prenom,
            @NotBlank @Size(max = 60) String nom,
            @Size(max = 80) String club,
            @Min(1) @Max(10) int niveau) {}

    public record Vue(Long id, String prenom, String nom, String club, int niveau) {
        public static Vue de(Joueur j) {
            return new Vue(j.getId(), j.getPrenom(), j.getNom(), j.getClub(), j.getNiveau());
        }
    }
}
