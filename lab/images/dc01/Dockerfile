FROM tessaro/agent
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends samba samba-ad-dc samba-ad-provision samba-vfs-modules smbclient winbind libnss-winbind ldb-tools ldap-utils acl attr >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; } \
 && rm -rf /tmp/apt.log /var/lib/apt/lists/* /etc/samba/smb.conf
COPY files/ /
COPY state.bin /tmp/state.bin
RUN unpack-state /tmp/state.bin
RUN chown root:wazuh /var/ossec/etc/ossec.conf /var/ossec/etc/client.keys && chmod 640 /var/ossec/etc/ossec.conf /var/ossec/etc/client.keys
