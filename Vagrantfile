Vagrant.configure("2") do |config|
  config.vm.box = "generic/ubuntu2004"
  config.vm.box_version = "4.3.12"

    (1..7).each do |i|
    config.vm.define "ubuntu-vm#{i}" do |node|
      node.vm.hostname = "ubuntu-vm#{i}"
      node.vm.network "private_network", ip: "192.168.33.#{10 + i}"

      node.vm.provider :libvirt do |libvirt|
        libvirt.cpus = 2
        libvirt.memory = 2096
        libvirt.storage :file, :size => '20G'
      end

      node.vm.synced_folder ".", "/vagrant-qemu"

      # Предварительная настройка сети и DNS
      node.vm.provision "shell", inline: <<-SHELL
        echo "Waiting for network..."
        for j in {1..10}; do
          ping -c1 8.8.8.8 && break
          sleep 5
        done
        rm -f /etc/resolv.conf
        echo "nameserver 8.8.8.8" > /etc/resolv.conf
        echo "nameserver 1.1.1.1" >> /etc/resolv.conf
        chattr +i /etc/resolv.conf
        echo "Updating packages with retries..."
        for j in {1..5}; do
          apt-get update && break
          echo "Retrying apt-get update in 10s..."
          sleep 10
        done
      SHELL

      # Основной скрипт для VM
      node.vm.provision "shell", path: "script_vm#{i}.sh"
    end
  end
end

