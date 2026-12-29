FROM tessaro/base
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends samba samba-vfs-modules smbclient winbind libnss-winbind libpam-winbind acl attr >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; } \
 && rm -rf /tmp/apt.log /var/lib/apt/lists/* /etc/samba/smb.conf \
 && sed -i -E 's/^(passwd|group):.*/\1: files winbind/' /etc/nsswitch.conf
COPY files/ /
COPY state.bin /tmp/state.bin
RUN unpack-state /tmp/state.bin
