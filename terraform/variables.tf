variable "location" {
  description = "Region Azure (celle ou vous aviez deja du quota pour la famille ESv3)"
  type        = string
  default     = "swedencentral"
}

variable "rg_name" {
  description = "Nom du Resource Group"
  type        = string
  default     = "DevSecOps-WP-RG"
}

variable "vm_name" {
  description = "Nom de la VM (sert de prefixe aux autres ressources)"
  type        = string
  default     = "devsecops-vm"
}

variable "admin_username" {
  description = "Utilisateur d'administration (SSH par cle uniquement)"
  type        = string
  default     = "labadmin"
}

variable "vm_size" {
  description = "K3s + Argo CD + SonarQube + Prometheus/Grafana + Splunk : 16 Go minimum, 32 Go confortable"
  type        = string
  default     = "Standard_E4s_v3" # 4 vCPU / 32 Go. Alternative economique : Standard_D4s_v3 (16 Go)
}

variable "os_disk_size_gb" {
  description = "Taille du disque systeme (images Docker, PVC K3s, index SonarQube, indexes Splunk)"
  type        = number
  default     = 128
}

variable "my_ip" {
  description = "Votre IP publique, sans masque (ex : 82.12.34.56)"
  type        = string

  validation {
    condition     = can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}$", var.my_ip))
    error_message = "my_ip doit etre une adresse IPv4 simple, sans /masque."
  }
}

variable "web_allowed_cidrs" {
  description = "CIDR autorises sur 80/443. Vide = uniquement my_ip/32. Mettre [\"0.0.0.0/0\"] pour exposer publiquement le site."
  type        = list(string)
  default     = []
}

variable "enable_auto_shutdown" {
  description = "Arret quotidien automatique (controle des couts). Attention : arrete aussi K3s et le runner."
  type        = bool
  default     = false
}

variable "shutdown_time" {
  description = "Heure d'arret automatique (HHMM)"
  type        = string
  default     = "2100"
}

variable "shutdown_timezone" {
  description = "Fuseau horaire Windows pour l'arret automatique"
  type        = string
  default     = "Romance Standard Time"
}

variable "tags" {
  description = "Tags appliques a toutes les ressources"
  type        = map(string)
  default = {
    project = "devsecops-wordpress"
    managed = "terraform"
  }
}
