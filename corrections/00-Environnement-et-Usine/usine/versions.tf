# ==============================================================================
# Usine partagée de la formation MG7080 (Learner Lab du FORMATEUR)
# usine-gitlab : GitLab CE + registre d'images (certificats Let's Encrypt)
# usine-ci     : Jenkins + SonarQube Community Build derrière Caddy (HTTPS)
# Atelier 00 : les stagiaires s'y connectent ; Ateliers 01, 04, 06, 07, 08 : ils l'utilisent.
# État local, sur le poste du formateur (ou son bootstrap) : il ne contient aucun secret
# de stagiaire, mais garde-le jusqu'à la destruction de l'usine.
# ==============================================================================
terraform {
  required_version = ">= 1.8.0" # OpenTofu

  required_providers {
    aws    = { source = "hashicorp/aws", version = "~> 5.0" }
    random = { source = "hashicorp/random", version = "~> 3.6" }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      projet   = "formation-mg7080"
      role     = "usine"
      gere_par = "opentofu"
    }
  }
}
