# Build from the repository root (workspace root):
#   docker build -f server/Dockerfile .
# lotus-share: ảnh gốc ghim digest (đo 18/11/2026; Dependabot docker cập nhật). Đổi thẻ thì đổi cả digest.
# Cùng Debian với ảnh chạy: thẻ không ghi tên Debian dựng trên trixie (glibc 2.41), tệp chạy không mở được trên bookworm (glibc 2.36).
FROM rust:1.100-bookworm@sha256:ee8a3230f0354f37138a93947f3e75893448215e160623e125340aa2da114b1d AS builder

WORKDIR /app

COPY Cargo.toml Cargo.lock ./
COPY packages/core ./packages/core
COPY packages/localsend_isolates/rust ./packages/localsend_isolates/rust
COPY server ./server
COPY cli ./cli

RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/app/target \
    cargo build --release -p server && cp target/release/server /server-bin

FROM debian:bookworm@sha256:b67460dbc208490b4a9bc304fbf64bdbba683ac535343686e2fe5639eeffd9e6 AS runtime

COPY --from=builder /server-bin /server

EXPOSE 3000
ENTRYPOINT ["/server"]
