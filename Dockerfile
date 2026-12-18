# syntax=docker/dockerfile:1

# ==========================================
# Stage 1: Build the Rust binary
# ==========================================
FROM rust:1-slim-bookworm AS builder

WORKDIR /app

# 의존성 레이어 캐싱을 위해 매니페스트만 먼저 복사 후 더미 빌드 수행
COPY Cargo.toml Cargo.lock* ./
RUN mkdir -p src \
    && echo "fn main() {}" > src/main.rs \
    && cargo build --release \
    && cargo clean --release -p hookplayers-backend \
    && rm -rf src

# 실제 소스 코드 복사 및 릴리즈 빌드
COPY src ./src
RUN cargo build --release

# ==========================================
# Stage 2: Minimal runtime image
# ==========================================
FROM debian:bookworm-slim AS runtime

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# 보안을 위한 non-root 사용자 생성
RUN useradd --create-home --uid 10001 appuser

WORKDIR /app

COPY --from=builder /app/target/release/hookplayers-backend /usr/local/bin/hookplayers-backend

ENV HOST=0.0.0.0 \
    PORT=3000 \
    RUST_LOG=hookplayers_backend=info,tower_http=info

EXPOSE 3000

USER appuser

CMD ["hookplayers-backend"]
