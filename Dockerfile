FROM docker.io/cloudron/base:6.0.2@sha256:3b2c72e405f6e04abd52d22fc285e08710df9e6bdaef3c1850b0c27f00d5bc7b

ARG NODECODE_VERSION=0.1.23
ARG NODECODE_COMMIT=4512b74b2
ARG NODECODE_SHA256=68777dc33e811353afdc667fd7c0fe95d3678704437db77636db594037720ea0

LABEL org.opencontainers.image.title="Nodecode for Cloudron" \
      org.opencontainers.image.description="Self-hosted MIT open-source Nodecode Common Lisp coding agent gateway and web UI packaged for Cloudron" \
      org.opencontainers.image.url="https://nodecode.ai/" \
      org.opencontainers.image.documentation="https://nodecode.ai/docs/gateway" \
      org.opencontainers.image.source="https://github.com/ThomShark/nodecode-cloudron" \
      org.opencontainers.image.version="${NODECODE_VERSION}" \
      org.opencontainers.image.licenses="MIT"

RUN mkdir -p /app/code/nodecode /app/data \
 && curl -fsSL "https://github.com/nodecode-ai/nodecode/releases/download/v${NODECODE_VERSION}/nodecode-${NODECODE_COMMIT}-x86_64-linux.tar.gz" -o /tmp/nodecode.tar.gz \
 && echo "${NODECODE_SHA256}  /tmp/nodecode.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/nodecode.tar.gz --strip-components=1 -C /app/code/nodecode \
 && rm -f /tmp/nodecode.tar.gz \
 && ln -sf /app/code/nodecode/nodecode /usr/local/bin/nodecode \
 && chown -R cloudron:cloudron /app/code

COPY start.sh /app/code/start.sh
RUN chmod 0755 /app/code/start.sh

WORKDIR /app/code
EXPOSE 8000

CMD ["/app/code/start.sh"]
