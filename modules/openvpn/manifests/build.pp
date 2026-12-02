define openvpn::build(
  $uid		= undef,
  $status	= undef,
  $mail         = undef,
) {

  #build cert
  if $status == 'pending' and $mail {

    #build cert
    exec { "build cert for ${uid}":
      command     => "/bin/bash -c './easyrsa --batch --dn-mode=org --req-email=\"${mail}\" build-client-full ${uid} nopass'",
      cwd         => "/etc/openvpn/server/${facts['networking']['fqdn']}/easy-rsa",
      logoutput   => true,
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
    } ->

    #build client conf, save in ldap, delete private key and temp file
    exec { "create openvpn client conf for ${uid}":
      command     => "/etc/maadix/scripts/openvpn_cert_build.sh ${uid}",
      logoutput   => true,
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
    } ->

    #send download link
    exec { "download link for ${uid}":
      command     => "/usr/share/mxcp/venv3/bin/python3 manage.py vpn_mail --type download --uid ${uid}",
      cwd         => '/usr/share/mxcp/maadix-cpanel',
      user        => 'mxcp',
      logoutput   => true,
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
    }

  }

}
