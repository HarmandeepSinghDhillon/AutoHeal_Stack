# ==============================================================================
# Puppet Production Manifest: site.pp
# Enforces Continuous State & Self-Healing for web-app-node
# ==============================================================================

node 'web-app-node' {

  # 1. Manage Application Directories
  file { ['/opt/app', '/var/www', '/var/www/html']:
    ensure => directory,
    owner  => 'ubuntu',
    group  => 'ubuntu',
    mode   => '0755',
  }

  # 2. Enforce React HTML entrypoint (Auto-restores if deleted in chaos test)
  file { '/var/www/html/index.html':
    ensure  => file,
    owner   => 'www-data',
    group   => 'www-data',
    mode    => '0644',
    replace => false, # Keep existing build if present, but restore if removed
    content => @(HTML),
      <!doctype html>
      <html lang="en">
      <head>
        <meta charset="UTF-8" />
        <title>AutoHeal Stack — React Dashboard</title>
        <style>
          body { font-family: system-ui, sans-serif; background: #0f172a; color: #f8fafc; padding: 2rem; }
          .card { background: #1e293b; padding: 1.5rem; border-radius: 8px; border: 1px solid #334155; max-width: 600px; margin: auto; }
          .pill { background: #065f46; color: #6ee7b7; padding: 0.2rem 0.6rem; border-radius: 4px; font-weight: bold; }
        </style>
      </head>
      <body>
        <div class="card">
          <h2>🛡️ AutoHeal Stack Active</h2>
          <p>Status: <span class="pill">PUPPET SELF-HEALED</span></p>
          <p>The static dashboard was automatically restored by Puppet manifest.</p>
          <p><a href="/api/health" style="color:#38bdf8;">Verify API Endpoint &rarr;</a></p>
        </div>
      </body>
      </html>
      | HTML
    notify  => Service['nginx'],
  }

  # 3. Enforce Nginx Reverse Proxy Configuration
  file { '/etc/nginx/sites-available/default':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => @(CONF),
      server {
          listen 80 default_server;
          listen [::]:80 default_server;
          root /var/www/html;
          index index.html index.htm;
          server_name _;

          location / {
              try_files $uri $uri/ /index.html;
          }

          location /api/ {
              proxy_pass http://127.0.0.1:8080/api/;
              proxy_http_version 1.1;
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
          }
      }
      | CONF
    notify  => Service['nginx'],
  }

  # 4. Enforce Spring Boot Systemd Unit File
  file { '/etc/systemd/system/springboot.service':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => @(SERVICE),
      [Unit]
      Description=Java Spring Boot Cloud Telemetry API (Puppet Managed)
      After=network.target

      [Service]
      Type=simple
      User=ubuntu
      WorkingDirectory=/opt/app
      ExecStart=/usr/bin/java -Xms128m -Xmx256m -jar /opt/app/app.jar
      SuccessExitStatus=143
      Restart=always
      RestartSec=5
      StandardOutput=journal
      StandardError=journal
      SyslogIdentifier=springboot-app

      [Install]
      WantedBy=multi-user.target
      | SERVICE
    notify  => Exec['systemd-reload-springboot'],
  }

  exec { 'systemd-reload-springboot':
    command     => '/bin/systemctl daemon-reload',
    refreshonly => true,
    notify      => Service['springboot'],
  }

  # 5. Continuous Service State Enforcement (Self-Healing)
  service { 'nginx':
    ensure     => running,
    enable     => true,
    hasrestart => true,
    hasstatus  => true,
  }

  service { 'springboot':
    ensure     => running,
    enable     => true,
    hasrestart => true,
    hasstatus  => true,
    require    => [File['/etc/systemd/system/springboot.service'], Exec['systemd-reload-springboot']],
  }

  service { 'nagios-nrpe-server':
    ensure     => running,
    enable     => true,
    hasrestart => true,
    hasstatus  => true,
  }
}

node default {
  # Default node catch-all
  notify { "Node ${::hostname} checked into Puppet Master": }
}
