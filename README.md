# Case de Sucesso: Migração GLPI 10 para 11

Projeto prático de migração do **GLPI 10.0.12**, executado em um ambiente legado **XAMPP/Windows**, para o **GLPI 11.0.8** em infraestrutura **Ubuntu Server**.

O processo foi desenhado utilizando uma estratégia de migração controlada, preservando o banco de dados original e utilizando uma cópia independente da base para execução e validação do upgrade.

## 📋 Cenário do Projeto

### Ambiente de Origem

* **Versão:** GLPI 10.0.12
* **SO/Infra:** XAMPP / Windows
* **Banco de Dados:** MySQL

### Ambiente de Destino

* **Versão:** GLPI 11.0.8
* **SO/Infra:** Ubuntu Server
* **Serviços:** Apache2, PHP
* **Banco de Dados:** MySQL

## 🔄 Arquitetura do Fluxo de Migração
A transição foi estruturada em etapas para reduzir riscos e manter o ambiente de origem preservado durante todo o processo:

text
GLPI 10.0.12
XAMPP / Windows
       │
       │ mysqldump
       ▼
    glpi.sql
       │
       │ Transferência
       ▼
Atualização glpi 11.0.8 ---script atualizar_glpi_11
       │
       │ 
       ▼
glpidb_migracao
       │
       │ GLPI 11.0.8
       ▼
 database:update
       │
       ├── migration:utf8mb4
       ├── migration:unsigned_keys
       └── migration:formcreator_plugin_to_core
       │
       ▼
GLPI 11.0.8
Homologação e validação


### Etapas

**1. Extração**
GLPI 10.0.12 → `mysqldump` → geração do `glpi.sql`

**2. Transferência e importação**
`glpi.sql` → banco `glpidb_migracao`

**3. Atualização glpi para 11.0.8**
Dar permissão de execução
chmod +x /root/atualizar_glpi.sh
Executar atualizar_glpi_11
/root/atualizar_glpi.sh

**4. Apontamento da aplicação**
GLPI 11.0.8 → banco `glpidb_migracao`

**5. Atualização do banco**
Execução do `database:update`

**6. Adequações estruturais**
UTF8MB4, chaves unsigned e migração do Formcreator

**7. Homologação**
Validação dos dados, autenticação, chamados, ativos, entidades e demais funcionalidades essenciais.

# ⚙️ Execução Passo a Passo

## 1. Preparação do Banco de Migração

Para isolar o ambiente, foi criado um banco de dados dedicado, mantendo a base original preservada.

sql
CREATE DATABASE glpidb_migracao
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

GRANT ALL PRIVILEGES ON glpidb_migracao.* TO 'glpi'@'localhost';

FLUSH PRIVILEGES;


A estrutura ficou organizada da seguinte forma:

text
glpidb
└── Banco original preservado

glpidb_migracao
└── Cópia utilizada no processo de migração




## 2. Geração do Backup

No ambiente Windows com XAMPP, foi utilizado o `mysqldump` para gerar uma cópia lógica da base.

A partir do diretório:

text
C:\xampp\mysql\bin


Foi executado:


mysqldump -u root -p --single-transaction --routines --triggers glpidb > glpi.sql


O arquivo `glpi.sql` foi posteriormente transferido para o Ubuntu Server.

> ⚠️ O dump contém dados da aplicação e não deve ser versionado ou publicado em repositórios públicos.



## 3. Importação no Novo Servidor

Com o arquivo transferido para o Ubuntu Server, foi realizada a importação no banco de migração:


mysql -u glpi -p glpidb_migracao < glpi.sql


Após a importação, foram realizadas validações de estrutura e quantidade de registros.

Exemplo de validação:

sql
SELECT COUNT(*) FROM glpi_tickets;
SELECT COUNT(*) FROM glpi_users;


Resultado validado no ambiente de teste:

text
Tickets: 7.881
Usuários: 462




## 4. Apontamento do Banco no GLPI 11

O GLPI 11 foi configurado para utilizar a base migrada.

Arquivo:

text
/etc/glpi/config_db.php


Configuração anterior:

php
public $dbdefault = 'glpidb';


Configuração utilizada no teste:

php
public $dbdefault = 'glpidb_migracao';


Dessa forma, a aplicação GLPI 11 passou a trabalhar sobre a cópia da base do GLPI 10.0.12.



## 5. Validação de Conexão e Esquema

Antes da atualização, foram executados comandos de diagnóstico:


cd /usr/share/glpi

sudo -u www-data php bin/console glpi:system:status

sudo -u www-data php bin/console database:check


Resultado:

text
Esquema do banco de dados está OK.




## 6. Atualização do Banco para o GLPI 11.0.8

Com a aplicação conectada ao banco migrado, foi executado:


sudo -u www-data php bin/console database:update


O GLPI identificou a versão da base e aplicou as migrações necessárias.

Resultado apresentado pelo processo:

text
Versão do GLPI                   | 10.0.12 | 11.0.8
Versão do banco de dados do GLPI | 10.0.12 | 11.0.8


O processo percorreu as versões intermediárias necessárias até concluir:

text
A atualização para a versão 11.0.8 foi concluída.

Atualização concluída.




## 7. Gestão da Chave Criptográfica

Para preservar a compatibilidade com dados protegidos pela instalação anterior, a chave criptográfica utilizada pelo GLPI 10.0.12 foi preservada e copiada para a nova instalação.

Antes da substituição, foi mantida uma cópia da chave existente:
cp /etc/glpi/glpicrypt.key /etc/glpi/glpicrypt_old.key

Em seguida, a chave proveniente da instalação anterior foi copiada:
cp glpicrypt.key /etc/glpi/

## 8. Adequações Estruturais e Migrações Adicionais
Após a atualização principal, o GLPI apresentou avisos relacionados à estrutura do banco de dados.

### UTF8MB4
Foram identificadas 11 tabelas utilizando o conjunto de caracteres `utf8mb3`.
Foi executado:
sudo -u www-data php bin/console migration:utf8mb4

### Chaves Unsigned
Foram identificadas 25 colunas relacionadas a chaves primárias ou estrangeiras utilizando `signed integers`.
Foi executado:
sudo -u www-data php bin/console migration:unsigned_keys

### Formcreator
Foram identificados formulários provenientes do antigo plugin Formcreator.
Foi executada a migração para o mecanismo incorporado ao core:
sudo -u www-data php bin/console migration:formcreator_plugin_to_core

## 9. Validação Final
Após todas as migrações, foram executadas novas verificações:
sudo -u www-data php bin/console database:check
sudo -u www-data php bin/console glpi:system:status

Também foram validados os principais componentes da aplicação:

* Chamados e históricos
* Usuários
* Perfis e permissões
* Entidades
* Ativos
* Categorias
* Formulários
* Configurações
* Plugins compatíveis



# ✅ Resultados Alcançados
A migração foi concluída com sucesso em ambiente controlado, mantendo o banco de dados original preservado durante todo o processo.

### Entregas validadas

* Upgrade do GLPI **10.0.12 → 11.0.8**
* Preservação dos dados da base migrada
* Validação de **7.881 chamados**
* Validação de **462 usuários**
* Atualização do schema do banco
* Adequação para **UTF8MB4**
* Atualização das chaves para `unsigned`
* Migração dos formulários do Formcreator para o core
* Preservação da chave criptográfica
* Validação final da aplicação

# 🧠 Hard Skills Aplicadas
### Infraestrutura

* Linux / Ubuntu Server
* Apache2
* PHP
* Administração de servidores

### Banco de Dados

* MySQL
* `mysqldump`
* Backup e Restore
* Administração de usuários e privilégios
* Migração e atualização de schema

### Aplicações

* GLPI
* GLPI Console
* Migração de versões
* Gestão de plugins e formulários

### Metodologia

* Migração controlada
* Homologação
* Troubleshooting
* Validação de integridade
* Gestão de configuração
* Estratégia de rollback
* Preservação do ambiente de origem


![alt text](image.png)