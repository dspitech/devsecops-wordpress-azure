output "public_ip_address" {
  description = "IP publique de la VM"
  value       = azurerm_public_ip.pip.ip_address
}

output "ssh_command" {
  description = "Connexion SSH"
  value       = "ssh -i ${abspath(local_sensitive_file.private_key.filename)} ${var.admin_username}@${azurerm_public_ip.pip.ip_address}"
}

output "ansible_ping_command" {
  description = "Test de connectivite Ansible"
  value       = "cd ../ansible && ansible -i inventory.ini devsecops -m ping"
}

output "private_key_path" {
  value     = local_sensitive_file.private_key.filename
  sensitive = true
}
