FROM golang:1.22 AS http-util-builder
WORKDIR /src
COPY ut_http_util/ .
RUN go build -o /ut_http_util .

FROM debian:trixie-slim

# Disable interactive mode
ENV DEBIAN_FRONTEND noninteractive

# Set working directory
WORKDIR /app

# Install nano and ca-certificates
RUN apt-get update && apt-get install -y nano ca-certificates

# Copy project files
COPY ./build/core .
COPY ./build/oldunreal .
COPY ./build/mutators .
COPY ./build/inis .
COPY ./fragonnet-release/FragonNet*.u ./fragonnet-release/FragonNet*.int ./System/
COPY ./fragonnet-release/pose-relay-* /usr/local/bin/
COPY ./start-server.sh /usr/local/bin/
RUN arch=$(dpkg --print-architecture) && test -x "./System/ucc-bin-$arch" && \
    chmod +x "/usr/local/bin/pose-relay-$arch" && \
    ln -s "pose-relay-$arch" /usr/local/bin/pose-relay
COPY --from=http-util-builder /ut_http_util /usr/local/bin/ut_http_util

# Expose ports
EXPOSE 7777/udp 7778/udp 7779/udp 7780/udp 8081/tcp

CMD ["bash", "/usr/local/bin/start-server.sh"]