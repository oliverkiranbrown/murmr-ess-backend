# Pull helm chart and build containers
cd setup-values && \
  helm upgrade --install \
    --namespace "ess" \
    ess oci://ghcr.io/element-hq/ess-helm/matrix-stack \
    -f hostnames.yaml \
    -f tls.yaml \
    -f auth.yaml \
    -f mrtc.yaml \
    --wait && \
  cd -