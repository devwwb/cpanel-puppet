class ipv6 (
  Boolean $enabled = str2bool($facts['ipv6']),
  String $fqdn     = $facts['networking']['fqdn'],
  String $hostname = $facts['networking']['hostname'],
  String $email    = 'admin@maadix.org',
) {

  if $enabled {

    if $facts['ipv6_enabled']{

      exec { 'sysctl net.ipv6.conf.all.disable_ipv6 0':
        command     => 'sysctl net.ipv6.conf.all.disable_ipv6=0',
        path        => ['/usr/sbin','/sbin'],
        logoutput   => true,
      }

      exec { 'sysctl net.ipv6.conf.all.forwarding 1':
        command     => 'sysctl net.ipv6.conf.all.forwarding=1',
        path        => ['/usr/sbin','/sbin'],
        logoutput   => true,
      }

      file_line{'sysctl.conf net.ipv6.conf.all.disable_ipv6 0':
        ensure => present,
        path   => '/etc/sysctl.conf',
        line   => 'net.ipv6.conf.all.disable_ipv6 = 0',
        match  => '^net.ipv6.conf.all.disable_ipv6.*$',
      }

      file_line{'sysctl.conf net.ipv6.conf.all.forwarding 1':
        ensure => present,
        path   => '/etc/sysctl.conf',
        line   => 'net.ipv6.conf.all.forwarding = 1',
        match  => '^net.ipv6.conf.all.forwarding.*$',
      }

      #mongo
      if $facts['mongodb_enabled']{
        ini_setting { 'mongo ipv6 true':
          ensure            => present,
          section           => 'net',
          setting           => 'ipv6',
          value             => 'true',
          path              => '/etc/mongod.conf',
          section_prefix    => '',
          section_suffix    => ':',
          indent_char       => " ",
          indent_width      => 2,
          key_val_separator => ':',
        }
      }

      #openvpn
      if $facts['openvpn_enabled']{
        file_line{'openvpn server-ipv6':
          ensure  => present,
          path    => "/etc/openvpn/server/${fqdn}.conf",
          line    => 'server-ipv6 fd42:42:42:42::/112',
          match   => '^server-ipv6.*$',
        }
      }

      #opendkim
      file_line { "opendkim public ipv6":
        path    => '/etc/opendkim/TrustedHosts',
        line    => "${facts['maadix_networking']['ipv6']['ip']}",
        ensure  => present,
        notify  => Service['opendkim'],
      }
      service { 'opendkim':
        ensure  => running,
        enable  => true,
      }

      #notify
      exec { 'ipv6 enabled admin notificaction':
        command     => "echo -e ' ' | mail -s 'IPV6 enabled in ${hostname}' ${email}",
        path        => ['/usr/bin','/bin'],
        logoutput   => true,
      }


    } else {

      #ipv6 /etc/hosts fqdn in sync with customfqdn module and host in helpers/init
      if $facts['maadix_networking']['ipv6']['enabled'] {
        file_line { 'fqdn ipv6 host':
          ensure    => absent,
          path      => '/etc/hosts',
          match     => "^${facts['maadix_networking']['ipv6']['ip']}.*${facts['networking']['fqdn']}.*${facts['networking']['hostname']}.*$",
          multiple  => true,
          match_for_absence => true,
        }
      }

      exec { 'sysctl net.ipv6.conf.all.disable_ipv6 1':
        command     => 'sysctl net.ipv6.conf.all.disable_ipv6=1',
        path        => ['/usr/sbin','/sbin'],
        logoutput   => true,
      }

      exec { 'sysctl net.ipv6.conf.all.forwarding 0':
        command     => 'sysctl net.ipv6.conf.all.forwarding=0',
        path        => ['/usr/sbin','/sbin'],
        logoutput   => true,
      }

      file_line{'sysctl.conf net.ipv6.conf.all.disable_ipv6 1':
        ensure => present,
        path   => '/etc/sysctl.conf',
        line   => 'net.ipv6.conf.all.disable_ipv6 = 1',
        match  => '^net.ipv6.conf.all.disable_ipv6.*$',
      }

      file_line{'sysctl.conf net.ipv6.conf.all.forwarding 0':
        ensure => present,
        path   => '/etc/sysctl.conf',
        line   => 'net.ipv6.conf.all.forwarding = 0',
        match  => '^net.ipv6.conf.all.forwarding.*$',
      }

      #mongo
      if $facts['mongodb_enabled']{
        ini_setting { 'mongo ipv6 false':
          ensure            => present,
          section           => 'net',
          setting           => 'ipv6',
          value             => 'false',
          path              => '/etc/mongod.conf',
          section_prefix    => '',
          section_suffix    => ':',
          indent_char       => " ",
          indent_width      => 2,
          key_val_separator => ':',
        }
      }

      #openvpn
      if $facts['openvpn_enabled']{
        file_line{'openvpn server-ipv6':
          ensure  => absent,
          path    => "/etc/openvpn/server/${fqdn}.conf",
          match   => '^server-ipv6.*$',
          match_for_absence => true,
        }
      }

      #spamassassin
      if $facts['spamassassin_enabled']{
        #this conf must by synced with spamassassin.pp
        $spamd_options = 'OPTIONS="-u debian-spamd -i 127.0.0.1 --create-prefs --max-children 5 --helper-home-dir -s /var/log/spamassassin/spamd.log"'
        file_line { 'enable spamassassin logs':
          path    => '/etc/default/spamd',
          line    => $spamd_options,
          match   => 'OPTIONS.*$',
        }
      }

      #opendkim
      file_line { "opendkim public ipv6":
        path    => '/etc/opendkim/TrustedHosts',
        line    => "${facts['maadix_networking']['ipv6']['ip']}",
        ensure  => absent,
        notify  => Service['opendkim'],
      }
      service { 'opendkim':
        ensure  => running,
        enable  => true,
      }

      #notify
      exec { 'ipv6 disabled admin notificaction':
        command     => "echo '' | mail -s 'IPV6 disabled in ${hostname}' ${email}",
        path        => ['/usr/bin','/bin'],
        logoutput   => true,
      }

    }

    exec { 'restart postfix after changes in /etc/hosts to rebuild chroot':
      command => '/usr/sbin/service postfix restart',
    }

  }

}
