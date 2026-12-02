define openvpn::renew(
  $uid		= undef,
  $status	= undef,
  $mail         = undef,
) {

  #revoke cert
  if $status == 'renew'{

    #revoke cert
    exec { "revoke cert for ${uid}":
      command     => "/bin/bash -c './easyrsa --batch revoke ${uid}'",
      cwd         => "/etc/openvpn/server/${facts['networking']['fqdn']}/easy-rsa",
      logoutput   => true,
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
      notify      => Exec['refresh crl'],
    } ->

    #reset ldap
    exec { 'clean vpnconfig for ${uid}':
      command     => "/usr/bin/ldapdelete -H ldapi:/// -Y EXTERNAL 'cn=${uid},ou=vpnconfig,dc=example,dc=tld'",
      onlyif      => "/usr/bin/ldapsearch -H ldapi:// -Y EXTERNAL -LLL -s base -b 'cn=${uid},ou=vpnconfig,dc=example,dc=tld'",
    } ->

    #send invitation link
    exec { "invitation link for ${uid}":
      command     => "/usr/share/mxcp/venv3/bin/python3 manage.py vpn_mail --type invite --uid ${uid}",
      cwd         => '/usr/share/mxcp/maadix-cpanel',
      user        => 'mxcp',
      logoutput   => true,  
      path        => ['/usr/bin', '/usr/sbin', '/bin'],
    } 

  }

}
