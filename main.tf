locals {
  common_tags = merge(
    var.tags,
    {
      Environment = var.environment
      ManagedBy   = "Terraform"
      Module      = "tf-module-rds"
      Name        = var.name
    }
  )

  # Determine default port based on engine
  default_port = var.port != null ? var.port : (
    var.engine == "postgres" ? 5432 :
    var.engine == "mysql" || var.engine == "mariadb" ? 3306 :
    var.engine == "oracle-ee" || var.engine == "oracle-se2" ? 1521 :
    var.engine == "sqlserver-ee" || var.engine == "sqlserver-se" || var.engine == "sqlserver-ex" || var.engine == "sqlserver-web" ? 1433 :
    null
  )

  # CloudWatch logs based on engine
  default_cloudwatch_logs = var.engine == "postgres" ? ["postgresql"] : var.engine == "mysql" || var.engine == "mariadb" ? ["error", "general", "slowquery"] : []

  cloudwatch_logs_exports = length(var.enabled_cloudwatch_logs_exports) > 0 ? var.enabled_cloudwatch_logs_exports : local.default_cloudwatch_logs
}

# DB Subnet Group
resource "aws_db_subnet_group" "this" {
  count = var.db_subnet_group_name == null && length(var.subnet_ids) > 0 ? 1 : 0

  name       = "${var.name}-subnet-group"
  subnet_ids = var.subnet_ids

  tags = merge(
    local.common_tags,
    {
      Name = "${var.name}-subnet-group"
    }
  )
}

# Enhanced Monitoring IAM Role
resource "aws_iam_role" "monitoring" {
  count = var.monitoring_interval > 0 && var.monitoring_role_arn == null ? 1 : 0

  assume_role_policy = jsonencode({
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
    Version = "2012-10-17"
  })

  name = "${var.name}-rds-monitoring-role"

  tags = merge(
    local.common_tags,
    {
      Name = "${var.name}-rds-monitoring-role"
    }
  )
}

resource "aws_iam_role_policy_attachment" "monitoring" {
  count = var.monitoring_interval > 0 && var.monitoring_role_arn == null ? 1 : 0

  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
  role       = aws_iam_role.monitoring[0].name
}

# RDS Instance
resource "aws_db_instance" "this" {
  allocated_storage                     = var.allocated_storage
  allow_major_version_upgrade           = var.allow_major_version_upgrade
  apply_immediately                     = var.apply_immediately
  auto_minor_version_upgrade            = var.auto_minor_version_upgrade
  backup_retention_period               = var.backup_retention_period
  backup_window                         = var.backup_window
  copy_tags_to_snapshot                 = var.copy_tags_to_snapshot
  db_name                               = var.database_name
  db_subnet_group_name                  = var.db_subnet_group_name != null ? var.db_subnet_group_name : (length(aws_db_subnet_group.this) > 0 ? aws_db_subnet_group.this[0].name : null)
  deletion_protection                   = var.deletion_protection
  enabled_cloudwatch_logs_exports       = local.cloudwatch_logs_exports
  engine                                = var.engine
  engine_version                        = var.engine_version
  final_snapshot_identifier             = var.skip_final_snapshot ? null : coalesce(var.final_snapshot_identifier, "${var.name}-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}")
  iam_database_authentication_enabled   = var.iam_database_authentication_enabled
  identifier                            = var.name
  instance_class                        = var.instance_class
  iops                                  = var.iops
  kms_key_id                            = var.kms_key_id
  maintenance_window                    = var.maintenance_window
  max_allocated_storage                 = var.max_allocated_storage
  monitoring_interval                   = var.monitoring_interval
  monitoring_role_arn                   = var.monitoring_interval > 0 ? (var.monitoring_role_arn != null ? var.monitoring_role_arn : aws_iam_role.monitoring[0].arn) : null
  multi_az                              = var.multi_az
  parameter_group_name                  = var.parameter_group_name
  password                              = var.password
  performance_insights_enabled          = var.performance_insights_enabled
  performance_insights_kms_key_id       = var.performance_insights_kms_key_id
  performance_insights_retention_period = var.performance_insights_enabled ? var.performance_insights_retention_period : null
  port                                  = local.default_port
  publicly_accessible                   = var.publicly_accessible
  skip_final_snapshot                   = var.skip_final_snapshot
  snapshot_identifier                   = var.snapshot_identifier
  storage_encrypted                     = var.storage_encrypted
  storage_throughput                    = var.storage_throughput
  storage_type                          = var.storage_type
  username                              = var.username
  vpc_security_group_ids                = var.vpc_security_group_ids

  tags = local.common_tags

  lifecycle {
    ignore_changes = [
      snapshot_identifier,
      password,
    ]
  }
}
