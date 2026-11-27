#!/bin/bash
set -euo pipefail

dnf install -y httpd

# Prefer the EC2 public DNS name, then its private DNS name.
metadata=http://169.254.169.254/latest
server_dns=""
if token=$(curl -fsS --noproxy '*' --max-time 3 -X PUT "$metadata/api/token" \
    -H 'X-aws-ec2-metadata-token-ttl-seconds: 60'); then
    for field in public-hostname local-hostname; do
        server_dns=$(curl -fsS --noproxy '*' --max-time 3 \
            -H "X-aws-ec2-metadata-token: $token" "$metadata/meta-data/$field" || true)
        [[ "$server_dns" =~ ^[a-zA-Z0-9.-]+$ ]] && break
    done
fi

if [[ ! "$server_dns" =~ ^[a-zA-Z0-9.-]+$ ]]; then
    server_dns=$(hostname -f 2>/dev/null || hostname)
fi
[[ "$server_dns" =~ ^[a-zA-Z0-9._-]+$ ]] || server_dns="Unavailable"

cat > /var/www/html/index.html <<HTML
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta http-equiv="Cache-Control" content="no-store">
  <title>Big Billion Day | Sale Demo</title>
  <style>
    * { box-sizing: border-box; }
    body { margin: 0; background: #f6f2ff; color: #201432; font: 16px/1.5 system-ui, sans-serif; }
    .server { padding: 12px 5%; background: #211337; color: #fff; overflow-wrap: anywhere; }
    .server code { color: #f8de8b; }
    header { padding: clamp(36px, 8vw, 96px) 5%; background: #552997; color: #fff; }
    header p { margin: 0; }
    h1 { margin: 8px 0 12px; font-size: clamp(2.8rem, 8vw, 6rem); line-height: 1; }
    a { display: inline-block; margin-top: 20px; padding: 10px 18px; border-radius: 8px;
        background: #f8de8b; color: #211337; font-weight: 700; }
    main { padding: 24px 5% 48px; }
    .deals { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 190px), 1fr)); gap: 16px; }
    article { padding: 24px; border-radius: 16px; background: white; border: 1px solid #e5ddf3; }
    article h3, article p { margin: 0; }
    article p { margin-top: 8px; color: #552997; font-weight: 700; }
  </style>
</head>
<body>
  <div class="server">Server DNS: <code>$server_dns</code></div>
  <header>
    <p>EC2 storefront demo</p>
    <h1>Big Billion Day</h1>
    <p>Sample deals on tech, fashion and home essentials.</p>
    <a href="#deals">Browse deals</a>
  </header>
  <main id="deals">
    <h2>Sample deals</h2>
    <div class="deals">
      <article><h3>Smartphones</h3><p>From ₹9,999</p></article>
      <article><h3>Headphones</h3><p>From ₹999</p></article>
      <article><h3>Sneakers</h3><p>From ₹1,499</p></article>
      <article><h3>Home essentials</h3><p>From ₹499</p></article>
    </div>
  </main>
</body>
</html>
HTML

systemctl enable --now httpd
curl -fsS --noproxy '*' --max-time 5 http://127.0.0.1/ >/dev/null
