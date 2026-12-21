variable "project" {
  type        = string
  description = "Nome do projeto"
}

variable "client" {
  description = "Nome do cliente"
  type        = string
}

variable "vpc_cidr" {
  type = string

  validation {
    condition = can(cidrnetmask(var.vpc_cidr))
    error_message = "Informe um bloco CIDR IPv4 válido (ex.: 10.0.0.0/16)"
  }
}

variable "observability" {
  type        = bool
  description = "Identificar se o recurso vai ter observabilidade para monitoramento"
  default     = true
}

variable "vm_ports" {
  type = map(number)
  description = "Portas que serão liberadas nas Virtual Machine"
}

variable "devops_manager" {
  type = string
  description = "DevOps responsável pelo gerenciamento do recurso"
  default = "Head DevOps"
}