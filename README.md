# Implementação IaC: Cluster Privado + Banco Isolado (Terraform + Floci)

## 1. Objetivo da Arquitetura

Provisionar, utilizando **Terraform** e a documentação oficial do **AWS Provider**, uma infraestrutura validada localmente no **Floci**, composta por:

- **3 máquinas virtuais** em rede interna privada, capazes de se comunicar entre si.
- **1 máquina virtual de banco de dados**, isolada de acesso externo e protegida por regras explícitas de tráfego (permitindo conexão apenas a partir das máquinas autorizadas do cluster, na porta do banco).
- Código organizado por **módulos reutilizáveis** (`vpc`, `compute`) e **ambientes isolados** (`envs/dev`, `envs/prod`).

---

## 2. Estrutura de Diretórios

```text
.
├── modules/
│   ├── vpc/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── compute/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── envs/
    ├── dev/
    │   ├── provider.tf
    │   ├── variables.tf
    │   ├── locals.tf
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── terraform.tfvars
    └── prod/
        ├── provider.tf
        ├── variables.tf
        ├── locals.tf
        ├── main.tf
        ├── outputs.tf
        └── terraform.tfvars
```

---

## 3. Passo a Passo de Construção

### Etapa 0 — Preparação do Ambiente Local

- [X] Confirmar instalação do Terraform (`terraform version`).
- [X] Garantir que o serviço do **Floci** está rodando e acessível localmente.
- [X] Criar a estrutura de pastas vazia conforme o diagrama acima (começando por `envs/dev` e `modules/`).

---

### Etapa 1 — Configuração Base e Provider (`envs/dev`)

**Arquivos:** `provider.tf`, `variables.tf`, `locals.tf`, `terraform.tfvars`

- [X] Definir a versão mínima do provider `hashicorp/aws` em `provider.tf`.
- [X] Configurar o bloco `provider "aws"` em `provider.tf` apontando `endpoints` para o Floci, com região e credenciais fictícias de desenvolvimento.
- [ ] Declarar variáveis base em `variables.tf` (região, nome do projeto, ambiente, blocos CIDR, porta do banco) com blocos `validation` para evitar CIDRs inválidos.
- [ ] Definir tags padrão e prefixos de nomenclatura em `locals.tf`.
- [ ] Preencher os valores iniciais de desenvolvimento em `terraform.tfvars`.
- [ ] **Validação:** Rodar `terraform init` e `terraform validate` dentro de `envs/dev`.

**Onde consultar na documentação oficial:**

- Terraform Language: `developer.hashicorp.com/terraform/language` (blocos `terraform`, `provider`, `variable`, `locals`).
- AWS Provider Configuration: `registry.terraform.io/providers/hashicorp/aws/latest/docs` (seção *Provider Arguments* / `endpoints`).

---

### Etapa 2 — Módulo de Rede (`modules/vpc`)

**Arquivos:** `modules/vpc/variables.tf`, `main.tf`, `outputs.tf`

- [ ] Declarar entradas em `variables.tf` (CIDR da VPC, CIDRs das sub-redes, porta do banco de dados, tags base).
- [ ] Criar a VPC (`aws_vpc`) com resolução de DNS habilitada.
- [ ] Criar as sub-redes privadas (`aws_subnet`) sem atribuição automática de IP público (`map_public_ip_on_launch = false`), separando a camada do cluster da camada do banco de dados.
- [ ] Criar tabelas de rotas (`aws_route_table`) e associá-las às sub-redes (`aws_route_table_association`).
- [ ] *(Opcional / Defesa em profundidade)* Criar uma Network ACL (`aws_network_acl`) dedicada para a sub-rede do banco de dados.
- [ ] Criar dois Security Groups distintos (`aws_security_group`):
  - **SG do Cluster:** para as 3 máquinas internas.
  - **SG do Banco de Dados:** exclusivo para a instância de banco.
- [ ] Criar regras desacopladas de entrada e saída (`aws_vpc_security_group_ingress_rule` e `aws_vpc_security_group_egress_rule`):
  - Permitir comunicação interna entre os membros do **SG do Cluster** (auto-referência de Security Group, sem `0.0.0.0/0`).
  - Permitir entrada no **SG do Banco** apenas a partir do **SG do Cluster** na porta específica do banco.
  - Restringir o tráfego de saída (`egress`) do banco de dados ao estritamente necessário.
- [ ] Expor `vpc_id`, `subnet_ids` e os IDs dos dois Security Groups em `modules/vpc/outputs.tf`.
- [ ] Chamar `module "vpc"` no `envs/dev/main.tf` (`source = "../../modules/vpc"`).
- [ ] **Validação:** Rodar `terraform init`, `terraform plan` e `terraform apply` em `envs/dev` e conferir os recursos criados no estado.

**Recursos AWS para estudar no Registry:**

- `aws_vpc`
- `aws_subnet`
- `aws_route_table`
- `aws_route_table_association`
- `aws_network_acl` (opcional)
- `aws_security_group`
- `aws_vpc_security_group_ingress_rule`
- `aws_vpc_security_group_egress_rule`

---

### Etapa 3 — Módulo de Computação (`modules/compute`)

**Arquivos:** `modules/compute/variables.tf`, `main.tf`, `outputs.tf`

- [ ] Declarar entradas em `variables.tf` (IDs das sub-redes, IDs dos Security Groups, AMI, tipo de instância, chave pública SSH, mapa/lista dos nós do cluster, tags base).
- [ ] *(Opcional)* Configurar par de chaves (`aws_key_pair`) para acesso SSH.
- [ ] Provisionar as **3 instâncias do cluster** (`aws_instance`) utilizando `for_each` (identificadores nominais no estado), vinculadas à sub-rede do cluster e ao **SG do Cluster**.
- [ ] Provisionar a **1 instância de banco de dados** (`aws_instance`), vinculada à sub-rede isolada e ao **SG do Banco**.
- [ ] Expor IDs e IPs privados de todas as instâncias em `outputs.tf`.
- [ ] Conectar `module "compute"` no `envs/dev/main.tf` consumindo os `outputs` de `vpc`, e repassar os IPs privados para `envs/dev/outputs.tf`.
- [ ] **Validação:** Rodar `terraform init`, `terraform plan` e `terraform apply` em `envs/dev` e verificar todos os outputs gerados.

**Recursos AWS para estudar no Registry:**

- `aws_instance`
- `aws_key_pair`
- Meta-argumento `for_each` (`developer.hashicorp.com/terraform/language/meta-arguments/for_each`)

---

### Etapa 4 — Replicação para Produção (`envs/prod`) e Auditoria

- [ ] Replicar a configuração raiz para `envs/prod` reutilizando exatamente os mesmos blocos em `modules/`.
- [ ] Ajustar parâmetros específicos de `prod` em `envs/prod/terraform.tfvars` (CIDRs distintos, tamanhos de instância, nomes).
- [ ] Validar que `envs/dev` e `envs/prod` mantêm arquivos de estado (`terraform.tfstate`) totalmente independentes.
- [ ] Revisar `terraform state list` e `terraform output` em ambos os ambientes.

---

## 4. Checklist de Boas Práticas Durante o Desenvolvimento

- [ ] Nenhum valor de ID de recurso hardcoded (sempre usar referências entre recursos e `outputs` de módulos).
- [ ] Nenhuma regra de entrada aberta para `0.0.0.0/0` nas máquinas internas ou no banco.
- [ ] Toda alteração de `source` ou criação de novo bloco `module` seguida de `terraform init`.
- [ ] Nenhuma credencial ou chave privada commitada no controle de versão (`.gitignore` cobrindo `.terraform/`, `*.tfstate`, `*.tfstate.backup` e chaves locais).