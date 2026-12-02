output "ips" {
  description = "IP publiques des machines (inventaire Ansible)"
  value       = aws_instance.node[*].public_ip
}

output "vpc_id" {
  value = module.reseau.vpc_id
}
