FROM tessaro/base AS state
COPY state.bin /tmp/state.bin
RUN mkdir -p /var/lib/wazuh-indexer && unpack-state /tmp/state.bin
FROM wazuh/wazuh-indexer:4.14.12@sha256:0f2510adb97bd9fb7032138728c4cb71bc296824f6f399a7fd3412ff37b5dfcf
COPY --chown=wazuh-indexer:wazuh-indexer --chmod=600 opensearch.yml /usr/share/wazuh-indexer/config/opensearch.yml
COPY --chown=wazuh-indexer:wazuh-indexer --chmod=600 internal_users.yml /usr/share/wazuh-indexer/config/opensearch-security/internal_users.yml
COPY --chown=wazuh-indexer:wazuh-indexer --chmod=600 certs/ /usr/share/wazuh-indexer/config/certs/
COPY --from=state --chown=wazuh-indexer:wazuh-indexer /var/lib/wazuh-indexer/ /var/lib/wazuh-indexer/
