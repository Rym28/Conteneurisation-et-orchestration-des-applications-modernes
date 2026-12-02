variable "region" {
  description = "Région AWS"
  type        = string
  default     = "eu-west-3"
}

variable "env" {
  description = "Environnement : dev, recette ou prod"
  type        = string
  validation {
    condition     = contains(["dev", "recette", "prod"], var.env)
    error_message = "env doit valoir dev, recette ou prod."
  }
}

variable "nb_nodes" {
  description = "Nombre de machines"
  type        = number
  default     = 2
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

variable "cle_ssh_publique" {
  description = "Clé publique SSH déposée sur les machines (utilisateur ubuntu)"
  type        = string
}

variable "cidr_admin" {
  description = "Plage autorisée en SSH (ex. IP de la salle de formation)"
  type        = string
}

variable "passphrase_etat" {
  description = "Passphrase de chiffrement de l'état (16 caractères minimum)"
  type        = string
  sensitive   = true
}
