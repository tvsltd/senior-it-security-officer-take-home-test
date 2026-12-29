FROM wazuh/wazuh-dashboard:4.14.12@sha256:c4e3395ac49013d4d948ddbe90614927e6753462a6796c7deda393af94c3caf8
COPY --chown=wazuh-dashboard:wazuh-dashboard --chmod=600 opensearch_dashboards.yml /usr/share/wazuh-dashboard/config/opensearch_dashboards.yml
COPY --chown=wazuh-dashboard:wazuh-dashboard --chmod=700 certs/ /usr/share/wazuh-dashboard/certs/
COPY --chown=wazuh-dashboard:wazuh-dashboard wazuh.yml /usr/share/wazuh-dashboard/data/wazuh/config/wazuh.yml
