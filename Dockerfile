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

# Expose ports
EXPOSE 7777/udp 7778/udp 7779/tcp 8080/tcp

# Run the Unreal Tournament server
CMD ["sh", "-c", "case \"$(uname -m)\" in x86_64) BIN=./System/ucc-bin-amd64 ;; aarch64|arm64) BIN=./System/ucc-bin-arm64 ;; *) echo \"Unsupported arch: $(uname -m)\" >&2; exit 1 ;; esac; exec \"$BIN\" Server 'DM-Deck16][?mutator=fnn366.GiveWeapons,fnn366.NoItemsMap,fnn366.CmdMut,fnn366.ScoreSave,fnn366.BrightPlayer,ServerUtils.ServerUtils' -lanplay -nohomedir"]