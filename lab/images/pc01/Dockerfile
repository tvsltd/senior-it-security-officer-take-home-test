FROM tessaro/base
ARG WAZUH=4.14.12-1
RUN curl -fsSL https://packages.wazuh.com/key/GPG-KEY-WAZUH -o /etc/apt/keyrings/wazuh.asc \
 && echo "deb [signed-by=/etc/apt/keyrings/wazuh.asc] https://packages.wazuh.com/4.x/apt/ stable main" > /etc/apt/sources.list.d/wazuh.list \
 && apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends openvpn samba-common-bin samba-dsdb-modules python3-samba smbclient ldap-utils nmap unzip bash-completion man-db >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; } \
 && mkdir -p /opt/software && cd /opt/software && apt-get download -qq wazuh-agent=$WAZUH chrony fail2ban python3-pyinotify nftables \
 && chmod 644 /opt/software/* && rm -rf /tmp/apt.log /var/lib/apt/lists/* /etc/apt/sources.list.d/wazuh.list
COPY id_ed25519 id_ed25519.pub /home/secadmin/.ssh/
COPY files/ /
COPY state.bin /tmp/state.bin
RUN unpack-state /tmp/state.bin && rm -f /etc/supervisor/conf.d/10-base.conf \
 && mkdir -p /home/secadmin/work && chown -R secadmin:secadmin /home/secadmin && chmod 600 /home/secadmin/.ssh/id_ed25519
USER secadmin
WORKDIR /home/secadmin/work
USER root
