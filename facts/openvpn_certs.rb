require 'yaml'

Facter.add(:openvpn_certs, :type => :aggregate ) do

  allusers=Facter::Util::Resolution.exec('ldapsearch -H ldapi:// -Y EXTERNAL -LLL -s one -b "ou=sshd,ou=People,dc=example,dc=tld" "(objectClass=person)" | grep uid: | sed "s|.*: \(.*\)|\1|"')

  #uids
  chunk(:uid) do
    users = {}
    if not allusers.nil?
      allusers.each_line do |user|
        users[user.strip] = {:uid => user.strip}
      end
    end
    users
  end

  #status
  chunk(:status) do
    users = {}
    if not allusers.nil?
      allusers.each_line do |user|
        status=Facter::Util::Resolution.exec('ldapsearch -H ldapi:// -Y EXTERNAL -LLL -s base -b "cn=' + user.strip + ',ou=vpnconfig,dc=example,dc=tld" "(objectClass=file)" | grep status: | sed "s|.*: \(.*\)|\1|"')
        if not status.empty?
          users[user.strip] = {:status => status.strip}
        else
          users[user.strip] = {:status => false}
        end
      end
    end
    users
  end

  #mail
  chunk(:mail) do
    users = {}
    if not allusers.nil?
      allusers.each_line do |user|
        mail=Facter::Util::Resolution.exec('ldapsearch -H ldapi:// -Y EXTERNAL -LLL -s base -b "uid=' + user.strip + ',ou=sshd,ou=People,dc=example,dc=tld" "(objectClass=person)" | grep mail: | sed "s|.*: \(.*\)|\1|"')
        if not mail.empty?
          users[user.strip] = {:mail => mail.strip}
        else
          users[user.strip] = {:mail => false}
        end
      end
    end
    users
  end
end
