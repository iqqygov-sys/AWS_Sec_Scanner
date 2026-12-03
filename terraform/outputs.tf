output "cloudfront_distribution_domain" {
  description = "Public URL for the CloudFront frontend distribution"
  value       = "https://${aws_cloudfront_distribution.cdn.domain_name}"
}

output "api_gateway_endpoint" {
  description = "Base URL for the HTTP API Gateway"
  value       = aws_apigatewayv2_api.http_api.api_endpoint
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  value       = aws_dynamodb_table.scan_results.name
}