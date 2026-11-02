output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer."
  value       = aws_lb.web.dns_name
}

output "website_url" {
  description = "Open this HTTP URL to view the demo application."
  value       = "http://${aws_lb.web.dns_name}"
}

output "autoscaling_group_name" {
  value = aws_autoscaling_group.web.name
}

output "target_group_arn" {
  value = aws_lb_target_group.web.arn
}
