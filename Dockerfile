FROM ubuntu:26.04
RUN apt-get update && apt-get install -y --no-install-recommends \
    ldc dub build-essential libssl-dev zlib1g-dev ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY dub.json dub.selections.json ./
COPY source ./source
RUN dub build --compiler=ldc2 --build=release
COPY public ./public
COPY data/inventions.json ./data/inventions.json
RUN mkdir -p /app/data/runtime && chown -R 10001:10001 /app/data/runtime
USER 10001:10001
ENV PORT=8080 BIND_ADDRESS=0.0.0.0 STATE_DIR=/app/data/runtime
EXPOSE 8080
CMD ["./nuit-info"]
