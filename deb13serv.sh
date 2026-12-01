#!/bin/bash 

set -euo pipefail

apt update -y

echo "enable https apt..."
apt install ca-certificates dirmngr -yq
if [ -f /etc/apt/sources.list ]; then    
    sed -i '/cdrom:/d' /etc/apt/sources.list
    sed -i 's/http:/https:/g' /etc/apt/sources.list
fi

echo "adding docker and backports repos..."
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
. /etc/os-release
tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

echo "deb https://deb.debian.org/debian ${VERSION_CODENAME}-backports main" | tee /etc/apt/sources.list.d/backports.list

apt update -y

echo "installing main packages bunch..."
apt install -yq \
    ca-certificates \
    dirmngr \
    sudo \
    nano \
    acl \
    gnupg \
    lvm2 \
    iproute2 \
    ipset \
    nmap \
    fail2ban \
    ntfs-3g \
    cifs-utils \
    smbclient \
    dconf-cli \
    smartmontools \
    htop \
    iotop \
    tmux \
    unzip \
    mc \
    net-tools \
    plocate \
    curl \
    wget \
    parted \
    openssl \
    uuid-runtime \
    dnsutils \
    apt-listchanges \
    git \
    firewalld \
    kexec-tools
    
DEBIAN_FRONTEND=noninteractive apt install -y iptables-persistent

echo "installing docker engine & python..."
apt install -yq \
    python3 \
    python3-pip \
    python3-venv \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

apt -y autoremove

echo "updating db for plocate..."
sleep 1
updatedb

echo "setting up user for nginxui..."
if ! id "nginxui" &>/dev/null; then
    useradd -r -s /bin/bash -m -G adm nginxui
fi
mkdir -p /home/nginxui/.ssh
touch /home/nginxui/.ssh/authorized_keys
chown -R nginxui:nginxui /home/nginxui/.ssh
chmod 700 /home/nginxui/.ssh
chmod 600 /home/nginxui/.ssh/authorized_keys
if [ -d /etc/nginx ]; then
    setfacl -R -m u:nginxui:rwx /etc/nginx
    setfacl -dR -m u:nginxui:rwx /etc/nginx
fi

git clone -q https://github.com/parvenall/ubuntu-docker-firewall-bootstrap.git  firewalld_cockpit_script
chmod +x ~/firewalld_cockpit_script/docker-firewall-cockpit-bootstrap.sh
echo 'firewalld & cockpit script now in ~/firewalld_cockpit_script. Run: ~/firewalld_cockpit_script/docker-firewall-cockpit-bootstrap.sh --allow-ssh-from <YOUR_PUBLIC_IP>/32'

curl -fsSL webmin-setup-repo.sh https://raw.githubusercontent.com/webmin/webmin/master/webmin-setup-repo.sh
chmod +x webmin-setup-repo.sh
echo 'webmin repo setup'
webmin-setup-repo.sh --stable
echo 'webmin panel install'
apt install webmin -y --install-recommends

#reboot
