FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8
RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod +x /usr/sbin/policy-rc.d \
 && printf 'path-include /usr/share/man/*\n' > /etc/dpkg/dpkg.cfg.d/zz-man \
 && apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends openssh-server rsyslog cron supervisor sudo procps iproute2 iputils-ping \
      nano vim-tiny less jq lsb-release curl ca-certificates openssl python3 zstd bind9-dnsutils netcat-openbsd \
      awscli postgresql-client krb5-user >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; } \
 && rm -rf /tmp/apt.log /var/lib/apt/lists/* /etc/cron.daily/* /etc/logrotate.d/* /etc/update-motd.d/* /etc/motd \
 && sed -i '/imklog/d' /etc/rsyslog.conf \
 && useradd -m -s /bin/bash -c "Security Officer" secadmin \
 && printf 'secadmin ALL=(ALL) NOPASSWD:ALL\n' > /etc/sudoers.d/secadmin \
 && ln -sf /usr/share/zoneinfo/UTC /etc/localtime
COPY files/ /
RUN chmod 0755 /usr/local/bin/* /usr/local/sbin/* && chmod 0600 /etc/host.key \
 && install -d -m 700 -o secadmin -g secadmin /home/secadmin/.ssh \
 && install -m 600 -o secadmin -g secadmin /etc/ssh/secadmin.pub /home/secadmin/.ssh/authorized_keys
CMD ["/usr/local/sbin/boot"]
