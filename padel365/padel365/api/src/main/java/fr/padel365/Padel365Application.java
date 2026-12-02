package fr.padel365;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * Padel365 : suivi des matchs, de l'historique et des progrès des joueurs de padel.
 * Application fil rouge de la formation DevOps.
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class Padel365Application {

    public static void main(String[] args) {
        SpringApplication.run(Padel365Application.class, args);
    }
}
