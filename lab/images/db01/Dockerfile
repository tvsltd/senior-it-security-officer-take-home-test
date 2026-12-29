FROM tessaro/agent
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends postgresql-17 libfaketime >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; } \
 && rm -rf /tmp/apt.log /var/lib/apt/lists/*
COPY files/ /
COPY state.bin /tmp/state.bin
RUN chmod +x /usr/local/sbin/*.local && unpack-state /tmp/state.bin
RUN chown root:wazuh /var/ossec/etc/ossec.conf /var/ossec/etc/client.keys && chmod 640 /var/ossec/etc/ossec.conf /var/ossec/etc/client.keys
# The time library normally shares memory between processes, which stops sudo from working. Turn that off for every process.
RUN L=/usr/lib/$(uname -m)-linux-gnu/faketime/libfaketime.so.1 && grep -q FAKETIME_DISABLE_SHM $L \
 && LC_ALL=C sed -i 's/FAKETIME_DISABLE_SHM/PATH\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00/' $L
RUN echo "/usr/lib/$(uname -m)-linux-gnu/faketime/libfaketime.so.1" > /etc/ld.so.preload
