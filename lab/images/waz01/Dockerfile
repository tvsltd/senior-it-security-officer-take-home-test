FROM tessaro/base
ARG WAZUH=4.14.12
RUN curl -fsSL https://packages.wazuh.com/key/GPG-KEY-WAZUH -o /etc/apt/keyrings/wazuh.asc \
 && echo "deb [signed-by=/etc/apt/keyrings/wazuh.asc] https://packages.wazuh.com/4.x/apt/ stable main" > /etc/apt/sources.list.d/wazuh.list \
 && apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends wazuh-manager=$WAZUH-1 filebeat=7.10.2-2 >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; } \
 && curl -fsSL https://packages.wazuh.com/4.x/filebeat/wazuh-filebeat-0.4.tar.gz | tar -xz -C /usr/share/filebeat/module \
 && curl -fsSL -o /etc/filebeat/wazuh-template.json https://raw.githubusercontent.com/wazuh/wazuh/v$WAZUH/extensions/elasticsearch/7.x/wazuh-template.json \
 && rm -rf /tmp/apt.log /var/lib/apt/lists/* /etc/apt/sources.list.d/wazuh.list /var/ossec/queue/vd /var/ossec/tmp/vd* 
COPY files/ /
COPY state.bin /tmp/state.bin
RUN chown root:wazuh /var/ossec/etc/rules/company_rules.xml /var/ossec/etc/decoders/company_decoders.xml /var/ossec/etc/ossec.conf \
 && chmod 660 /var/ossec/etc/rules/company_rules.xml /var/ossec/etc/decoders/company_decoders.xml /var/ossec/etc/ossec.conf \
 && chmod go-w /etc/filebeat/filebeat.yml && unpack-state /tmp/state.bin
