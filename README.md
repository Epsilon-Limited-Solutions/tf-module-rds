# tf-module-rds

Production-ready Terraform module for AWS RDS with security and performance optimizations.

## Features

- Encryption at rest with KMS
- IAM database authentication
- Enhanced monitoring
- Performance Insights
- Automated backups
- Multi-AZ support
- CloudWatch logs export
- Deletion protection

## Usage

```hcl
module "database" {
  source = "./tf-module-rds"

  name               = "production-db"
  environment        = "production"
  engine             = "postgres"
  engine_version     = "15.4"
  instance_class     = "db.t3.medium"
  allocated_storage  = 100

  database_name = "myapp"
  username      = "admin"
  password      = var.db_password

  subnet_ids             = module.vpc.database_subnet_ids
  vpc_security_group_ids = [aws_security_group.database.id]

  multi_az            = true
  storage_encrypted   = true
  deletion_protection = true

  backup_retention_period = 30

  tags = {
    Application = "core"
  }
}
```
