#default fact por openvpn
Facter.add(:openvpn) do
  setcode do
    false
  end
end

