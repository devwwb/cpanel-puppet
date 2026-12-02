define openvpn::revoke(
  $uid		= undef,
  $status	= undef,
  $mail         = undef,
) {

  #revoke cert
  if $status == 'revoke'{

    #revoke cert
    exec { "revoke cert for ${uid}":
      command     => "/bin/bash -c './easyrsa --batch revoke ${uid}'",
      cwd         => "/etc/openvpn/server/${facts['networking']['fqdn']}/easy-rsa",
      logoutput   => true,
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
      notify      => Exec['refresh crl'],
    } ->

    #clean ldap
    exec { 'clean vpnconfig for ${uid}':
      command     => "/usr/bin/ldapdelete -H ldapi:/// -Y EXTERNAL 'cn=${uid},ou=vpnconfig,dc=example,dc=tld'",
      onlyif      => "/usr/bin/ldapsearch -H ldapi:// -Y EXTERNAL -LLL -s base -b 'cn=${uid},ou=vpnconfig,dc=example,dc=tld'",
    }
  }

}
