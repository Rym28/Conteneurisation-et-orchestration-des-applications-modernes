package fr.padel365.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * CORS ouvert uniquement pour le serveur de développement Vite (npm run dev).
 * En conteneur, Nginx sert le frontend et l'API sur la même origine : pas de CORS.
 */
@Configuration
public class WebConfig implements WebMvcConfigurer {

    private final String[] originesAutorisees;

    public WebConfig(@Value("${padel365.cors.origines:http://localhost:5173}") String[] originesAutorisees) {
        this.originesAutorisees = originesAutorisees;
    }

    @Override
    public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/api/**")
                .allowedOrigins(originesAutorisees)
                .allowedMethods("GET", "POST");
    }
}
