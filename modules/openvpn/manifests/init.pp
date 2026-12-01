class openvpn (
  Boolean $enabled   = str2bool($facts['openvpn']),
) {

  if $enabled {

    ## tasks in order ##

    #temp folder to generate certs
    file {'/root/vpn-tmp':
      ensure  => directory,
      mode    => '0700'
    }

    #openvpn script to build certs
    file {'/etc/maadix/scripts/openvpn_cert_build.sh':
      owner   => 'root',
      group   => 'root',
      mode    => '0700',
      content => template('openvpn/openvpn_cert_build.sh'),
    }

    #openvpn client conf template
    file {'/etc/maadix/scripts/openvpn_template':
      owner   => 'root',
      group   => 'root',
      mode    => '0700',
      content => template('openvpn/openvpn_template'),
    }

    #create certs
    create_resources(openvpn::build, $facts['openvpn_certs'])

    #revoke certs
    create_resources(openvpn::revoke, $facts['openvpn_certs'])

    #renew certs
    create_resources(openvpn::renew, $facts['openvpn_certs'])

    ## utilities ##

    #refresh crl
    exec { 'refresh crl':
      command     => "/bin/bash -c './easyrsa gen-crl'",
      cwd         => "/etc/openvpn/server/${facts['networking']['fqdn']}/easy-rsa",
      logoutput   => true,
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
      refreshonly => true,
      notify      => Exec['resync crl'],
    }

    #resync crl
    exec { 'resync crl':
      command     => "cp easy-rsa/keys/crl.pem crl.pem && chown nobody:nogroup crl.pem && cp easy-rsa/keys/crl.pem ../chroot/crl.pem && chown nobody:nogroup ../chroot/crl.pem",
      cwd         => "/etc/openvpn/server/${facts['networking']['fqdn']}",
      logoutput   => true,
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
      refreshonly => true,
      notify      => Exec['restart openvpn'],
    }

    #restart openvpn
    exec {'restart openvpn':
      command     => "service openvpn@${facts['networking']['fqdn']} restart",
      path	  => ['/usr/bin', '/usr/sbin', '/bin'],
      refreshonly => true,
    }

  }

}
