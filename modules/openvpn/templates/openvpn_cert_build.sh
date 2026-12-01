#!/bin/bash

#TODO
#exit error if param not provided
#exit error if uid not present in ldap ou=sshd,ou=People
#exit error if user doesn't have authorizedService=openvpn
#exit error if user email is not present
#check $1 param

#params
USER=$1
FQDN="<%= @facts['networking']['fqdn'] %>"
USERDN="uid=$USER,ou=sshd,ou=People,dc=example,dc=tld"
USERMAIL=`ldapsearch -Q -Y EXTERNAL -H ldapi:// -b $USERDN -s base | awk -F ": " '$1 == "mail" {print $2}'`
FILENAME="${USER}-${FQDN}.ovpn"
PATH="/root/vpn-tmp/${FILENAME}"

#echo "$USER $FQDN $USERMAIL $FILENAME $PATH"

echo "Build client conf"
CONF=$(/usr/bin/cat /etc/maadix/scripts/openvpn_template)
CA=$(/usr/bin/cat /etc/openvpn/server/${FQDN}/easy-rsa/keys/ca.crt)
CRT=$(/usr/bin/cat /etc/openvpn/server/${FQDN}/easy-rsa/keys/issued/${USER}.crt)
KEY=$(/usr/bin/cat /etc/openvpn/server/${FQDN}/easy-rsa/keys/private/${USER}.key)
TA=$(/usr/bin/cat /etc/openvpn/server/${FQDN}/easy-rsa/keys/ta.key)

read -r -d '' CLIENT <<EOM
<ca>
$CA
</ca>

<cert>
$CRT
</cert>

<key>
$KEY
</key>

<tls-crypt>
$TA
</tls-crypt>

EOM

echo "$CONF" > $PATH
echo "$CLIENT" >> $PATH

#save in ldap
/usr/bin/ldapmodify -Q -Y EXTERNAL -H ldapi:///  << EOF
dn: cn=$USER,ou=vpnconfig,dc=example,dc=tld
changetype: modify
replace: fileContent
fileContent:< file://$PATH
-
replace: fileName
fileName: $FILENAME
-
replace: status
status: notified
EOF

echo "Delete temp conf and private key"
#delete private key
/usr/bin/rm /etc/openvpn/server/${FQDN}/easy-rsa/keys/private/${USER}.key
#delete temp file
/usr/bin/rm $PATH

#send link
#echo "Send link to download"
#cd /usr/share/mxcp/maadix-cpanel/
#/usr/bin/sudo -u mxcp /usr/share/mxcp/venv3/bin/python3 manage.py vpn_mail --type download --uid ${USER}

