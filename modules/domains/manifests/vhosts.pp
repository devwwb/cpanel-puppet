define domains::vhosts(
  $cms                  = undef,
  $cms_type             = undef,
  $active		= undef,
  $webroot		= undef,
  $domain		= undef,
  $webmaster		= undef,
  $webmaster_type       = undef,
  $www			= undef,
  $regenerate           = undef,
  $dns			= undef,
  $oldwebmaster		= undef,
  $pool			= undef,
  $oldpool		= undef,
  $tree			= undef,
  $acl_enabled          = undef,
  $acl_apply            = undef,
  $mail                 = undef,
  $onion                = undef,
) {

  ## vars
  $path = $tree[-1]
  $path_acl = $tree[0]

  ## webroot. owner, group, and perms
  #webroot folder group
  case $pool {
    'fpmwww':  {
       $group = 'www-data'
    }
    default:  {
       $group = $pool
    }
  }
  case $oldpool {
    'fpmwww':  {
       $oldgroup = 'www-data'
    }
    default:  {
       $oldgroup = $oldpool
    }
  }

  #change perms/owner of domain webroot only if webmaster or pool changes for existent domains
  if (($webmaster != $oldwebmaster) and ($oldwebmaster != '')) or (($pool != $oldpool) and ($oldpool != '')){
    #webroot folder + owner/group and permissions
    if (($webmaster != $oldwebmaster) and ($oldwebmaster != '')) and (($pool != $oldpool) and ($oldpool != '')){
      file { $tree:
        ensure  => directory,
        owner   => $webmaster,
        group   => $group,
        mode    => '2770',
        notify  => Exec["owner recursive of $domain",
                        "group recursive of $domain",
                        'reload apache'
                       ],
      }
    } elsif ($webmaster != $oldwebmaster) and ($oldwebmaster != '') {
      file { $tree:
        ensure  => directory,
        owner   => $webmaster,
        group   => $group,
        mode    => '2770',
        notify  => Exec["owner recursive of $domain",
                        'reload apache'
                       ],
      }
    } elsif ($pool != $oldpool) and ($oldpool != '') {
      file { $tree:
        ensure  => directory,
        owner   => $webmaster,
        group   => $group,
        mode    => '2770',
        notify  => Exec["group recursive of $domain",
                        'reload apache'
                       ],
      }
    }

    #when domain is assigned to another webmaster or pool, change owner or group recursive
    #change only files and folders owned by oldwebmaster. If user has change the owner of a file or dir manually, leave it as is
    exec {"owner recursive of $domain":
      command      => "find /var/www/html/$domain -user $oldwebmaster -exec chown $webmaster {} +",
      refreshonly  => true,
      path         => ['/usr/bin', '/usr/sbin', '/bin'],
    }
    #change only files and folders owned by group oldpool. If user has change the group of a file or dir manually, leave it as is
    exec {"group recursive of $domain":
      command      => "find /var/www/html/$domain -group $oldgroup -exec chgrp $group {} +",
      refreshonly  => true,
      path         => ['/usr/bin', '/usr/sbin', '/bin'],
      notify       => Exec['clean php sessions'],
    }

  #perms/owner of domain webroot for new domains
  } elsif $oldwebmaster == '' {
    #webroot folder + owner/group and permissions
    file { $tree:
      ensure    => directory,
      owner     => $webmaster,
      group     => $group,
      mode      => '2770',
      notify    => Exec['reload apache'],
    }
  } else {
    file { $tree:
      ensure    => directory,
    }
  }

  #acl
  if $acl_apply {
    if $acl_enabled {
      $acl_action = 'exact'
    } else {
      $acl_action = 'purge'
    }
    posix_acl { "$path_acl":
      action     => $acl_action,
      permission => [
        "user::rwx",
        "group::rwx",
        "mask::rwx",
        "other::---",
        "user:$webmaster:rwx",
        "group:$group:rwx",
        "default:user::rwx",
        "default:group::rwx",
        "default:mask::rwx",
        "default:other::---",
        "default:user:$webmaster:rwx",
        "default:group:$group:rwx",
      ],
      provider   => posixacl,
      recursive  => true,
    }
    ldapdn{"set ou=acl,vd=$domain,o=hosting,dc=example,dc=tld status=ready":
      dn                  => "ou=acl,vd=$domain,o=hosting,dc=example,dc=tld",
      attributes          => ["status: ready"],
      unique_attributes   => ["status"],
      ensure              => present
    }
  }

  ### create vhosts and certs only if domain has DNS resolution and if domain is active
  if $dns and $active {

    #vhost non-ssl
    file {"/etc/apache2/ldap-enabled/$domain.conf":
      content	=> template('domains/vhost.erb'),
      notify	=> Exec['reload apache'],
    }

    #letsencrypt certs
    if $www {
      exec {"SSL for $domain":
        command	  => "certbot -d $domain -d www.$domain --agree-tos --email ${facts['adminmail']} --webroot --webroot-path $path --non-interactive --text --rsa-key-size 4096  certonly",
        path      => ['/usr/bin', '/usr/sbin', '/bin'],
        creates	  => "/etc/letsencrypt/live/$domain/cert.pem",
        require   => [
                     File[$path],
                     Exec['reload apache'],
                     ],
      }
    } else {
      exec {"SSL for $domain":
        command	  => "certbot -d $domain --agree-tos --email ${facts['adminmail']} --webroot --webroot-path $path --non-interactive --text --rsa-key-size 4096  certonly",
        path      => ['/usr/bin', '/usr/sbin', '/bin'],
        creates	  => "/etc/letsencrypt/live/$domain/cert.pem",
        require   => [
                     File[$path],
                     Exec['reload apache'],
                     ],
      }
    }

    if $regenerate {
      exec {"SSL expand for $domain":
        command	=> "certbot -d $domain -d www.$domain --agree-tos --expand --email ${facts['adminmail']} --webroot --webroot-path $path --non-interactive --text --rsa-key-size 4096  certonly",
        path      => ['/usr/bin', '/usr/sbin', '/bin'],
        require   => [
                     File[$path],
                     Exec['reload apache'],
                     ],
      }
    }

    #vhost ssl
    file {"/etc/apache2/ldap-enabled/$domain-ssl.conf":
      content	=> template('domains/vhost-ssl.erb'),
      require	=> Exec["SSL for $domain"],
      notify	=> Exec['reload apache end'],
    }

    if $facts['nginx_enabled'] {
      #nginx vhost
      file {"/etc/nginx/ldap-enabled/$domain.conf":
        content	=> template('domains/vhost-nginx.erb'),
        require	=> Exec["SSL for $domain"],
        notify	=> Exec['reload nginx'],
      }
    }

  }

  ## delete certs for inactive domains
  unless $active {
    #remove certs
    file {"/etc/letsencrypt/live/$domain":
      ensure    => absent,
      recurse   => true,
      force     => true,
    }
    file {"/etc/letsencrypt/archive/$domain":
      ensure    => absent,
      recurse   => true,
      force     => true,
    }
    file {"/etc/letsencrypt/renewal/$domain.conf":
      ensure    => absent,
    }
  }

  ## onion
  if $facts['tor_enabled'] and $onion {
    concat::fragment { "${domain}":
      content   => template('domains/tor-hiddenservice.erb'),
      target    => '/etc/tor/torhiddenservices',
      notify    => Exec['reload tor'],
    }
    #nginx onion vhost
    file {"/etc/nginx/onion-enabled/$domain.conf":
      content   => template('domains/tor-nginx.erb'),
      notify    => [
                   Exec['reload nginx'],
                   Exec['mxcp onions'],
                   ],
    }

  }

  ## snappymail domains
  if $mail and $facts['snappymail_enabled'] {
    file {"/var/www/snappymail/data/_data_/_default_/domains/$domain.json":
      content   => template('domains/snappy_domain.erb'),
      owner     => 'fpmsnappymail',
      group     => 'fpmsnappymail',
      mode      => '0644',
    }
  }

}

