output "project1_distribution_id" {
    description = "This is project1 cloudfront distribution id"
    value = aws_cloudfront_distribution.project1_cdn_distribution.id
}

output "project1_distribution_arn" {
    description = "This is project1 cloudfront distribution arn"
    value = aws_cloudfront_distribution.project1_cdn_distribution.arn
}

output "project1_website_url" {
    description = "This is the url for project1 website"
    value = aws_cloudfront_distribution.project1_cdn_distribution.domain_name
}