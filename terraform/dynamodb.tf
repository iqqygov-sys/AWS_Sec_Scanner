resource "aws_dynamodb_table" "scan_results" {
    name    = "${var.project_name}-scan-rsults-${var.environment}"
    billing_mode = "PAY_PER_REQUEST"
    hash_key = "ScanId"

    attribute {
        name = "ScanId"
        type = "S"

    }

    attrinute {
        name = "Domain"
        type = "S"
    }

    global_secondary_index{
        name       = "DomainIndex"
        hash_key   = "Domain"
        projection_type = "ALL"
    }

    point_in_time_recovery {
        enabled = true
    }

    server_side_encryption {
        enabled = true
    }
}

