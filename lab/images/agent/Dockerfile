FROM tessaro/base
ARG WAZUH=4.14.12-1
RUN curl -fsSL https://packages.wazuh.com/key/GPG-KEY-WAZUH -o /etc/apt/keyrings/wazuh.asc \
 && echo "deb [signed-by=/etc/apt/keyrings/wazuh.asc] https://packages.wazuh.com/4.x/apt/ stable main" > /etc/apt/sources.list.d/wazuh.list \
 && apt-get update -qq \
 && WAZUH_MANAGER=10.10.10.30 apt-get install -y -qq --no-install-recommends wazuh-agent=$WAZUH >/tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; } \
 && rm -rf /tmp/apt.log /var/lib/apt/lists/* /etc/apt/sources.list.d/wazuh.list
