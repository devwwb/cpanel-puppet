#check if jitsi is installed
Facter.add(:jitsi_group) do
  setcode do
    if File.file? '/usr/share/jicofo/jicofo.jar'
      true
    else
      false
    end
  end
end
