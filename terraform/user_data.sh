#!/bin/bash
set -euxo pipefail

dnf install -y httpd
systemctl enable --now httpd

cat > /var/www/html/index.html <<'HTML'
<!doctype html>
<html lang="en">
<head><meta charset="utf-8"><title>ASG + ALB Terraform Lab</title></head>
<body style="font-family:Arial,sans-serif;margin:3rem">
  <h1>Welcome to the Terraform ASG + ALB Lab</h1>
  <p>This Apache web application is deployed using an EC2 Auto Scaling Group behind an Application Load Balancer.</p>
  <p>Refresh the page to see requests distributed across instances.</p>
  <p><strong>Serving EC2 instance:</strong> <span id="instance">loading...</span></p>
  <script>fetch('/instance.txt').then(r=>r.text()).then(t=>document.getElementById('instance').textContent=t).catch(()=>document.getElementById('instance').textContent='unavailable');</script>
</body>
</html>
HTML

TOKEN=$(curl -fsS -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
INSTANCE_ID=$(curl -fsS -H "X-aws-ec2-metadata-token: ${TOKEN}" "http://169.254.169.254/latest/meta-data/instance-id")
printf '%s\n' "${INSTANCE_ID}" > /var/www/html/instance.txt
