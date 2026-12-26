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
COPY --from=http-util-builder /ut_http_util /usr/local/bin/ut_http_util

# Expose ports
EXPOSE 7777/udp 7778/udp 7779/udp 8081/tcp

# Start ut_http_util only when REDIRECT_URL or WEBHOOK_SECRET is set, then exec the UT server
CMD ["sh", "-c", "case \"$(uname -m)\" in x86_64) BIN=./System/ucc-bin-amd64 ;; aarch64|arm64) BIN=./System/ucc-bin-arm64 ;; *) echo \"Unsupported arch: $(uname -m)\" >&2; exit 1 ;; esac; if [ -n \"$ADMIN_PASSWORD\" ]; then sed -i \"s|^AdminPassword=.*|AdminPassword=$ADMIN_PASSWORD|\" ./System/UnrealTournament.ini; fi; if [ -n \"$REDIRECT_URL\" ]; then sed -i \"s|^RedirectToURL=.*|RedirectToURL=$REDIRECT_URL|\" ./System/UnrealTournament.ini; fi; if [ -n \"$REDIRECT_URL\" ] || [ -n \"$WEBHOOK_SECRET\" ]; then UCC_BIN=\"$BIN\" /usr/local/bin/ut_http_util & fi; exec \"$BIN\" Server 'DM-Deck16][?mutator=fnn367.GiveWeapons,fnn367.NoItemsMap,fnn367.CmdMut,fnn367.ScoreSave,fnn367.BrightPlayer,ServerUtils.ServerUtils' -lanplay -nohomedir"]