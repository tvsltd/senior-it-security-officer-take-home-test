FROM versity/versitygw@sha256:6c597c8e9f7aa4ea25ebc1c414349949d1b385a08eac84705e1ec2a876bb8158 AS gw
FROM tessaro/base
COPY --from=gw /usr/local/bin/versitygw /usr/local/bin/versitygw
COPY files/ /
COPY state.bin /tmp/state.bin
RUN chmod +x /usr/local/sbin/run-storage && rm -f /etc/supervisor/conf.d/10-base.conf && unpack-state /tmp/state.bin
