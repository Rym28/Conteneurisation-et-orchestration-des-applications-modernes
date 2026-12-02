package fr.padel365.version;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.info.BuildProperties;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * GET /api/version : quelle version tourne, construite à partir de quel commit ?
 * Évolution réalisée en pratique 2.1, puis utilisée pour vérifier chaque déploiement.
 */
@RestController
public class VersionController {

    public record Version(String application, String version, String commit) {}

    private final Version version;

    public VersionController(ObjectProvider<BuildProperties> build,
                             @Value("${padel365.commit:inconnu}") String commit) {
        BuildProperties infos = build.getIfAvailable();
        this.version = new Version("padel365-api", infos != null ? infos.getVersion() : "dev", commit);
    }

    @GetMapping("/api/version")
    public Version version() {
        return version;
    }
}
