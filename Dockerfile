# syntax=docker/dockerfile:1

# =============================================================================
# Stage 1: 호스트 아키텍처($BUILDPLATFORM)에서 네이티브 크로스 컴파일 (QEMU 미사용)
# =============================================================================
FROM --platform=$BUILDPLATFORM rust:1-slim-bookworm AS builder

ARG BUILDARCH
ARG TARGETARCH

# 타겟 아키텍처에 맞는 Rust 타겟 트리플 및 C 크로스 컴파일러(ring 등 빌드용) 설치
RUN set -eux; \
    BUILD_ARCH="${BUILDARCH:-$(dpkg --print-architecture)}"; \
    TARGET_ARCH="${TARGETARCH:-$BUILD_ARCH}"; \
    case "$TARGET_ARCH" in \
        amd64) RUST_TARGET="x86_64-unknown-linux-gnu" ;; \
        arm64) RUST_TARGET="aarch64-unknown-linux-gnu" ;; \
        *) echo "Unsupported TARGETARCH: $TARGET_ARCH" >&2; exit 1 ;; \
    esac; \
    echo "$RUST_TARGET" > /tmp/rust_target; \
    if [ "$BUILD_ARCH" != "$TARGET_ARCH" ]; then \
        apt-get update; \
        if [ "$TARGET_ARCH" = "arm64" ]; then \
            apt-get install -y --no-install-recommends gcc-aarch64-linux-gnu libc6-dev-arm64-cross; \
        elif [ "$TARGET_ARCH" = "amd64" ]; then \
            apt-get install -y --no-install-recommends gcc-x86-64-linux-gnu libc6-dev-amd64-cross; \
        fi; \
        rm -rf /var/lib/apt/lists/*; \
        rustup target add "$RUST_TARGET"; \
    fi

ENV CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER=aarch64-linux-gnu-gcc \
    CC_aarch64_unknown_linux_gnu=aarch64-linux-gnu-gcc \
    AR_aarch64_unknown_linux_gnu=aarch64-linux-gnu-ar \
    CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER=x86_64-linux-gnu-gcc \
    CC_x86_64_unknown_linux_gnu=x86_64-linux-gnu-gcc \
    AR_x86_64_unknown_linux_gnu=x86_64-linux-gnu-ar \
    CARGO_INCREMENTAL=0

WORKDIR /app

# 의존성 레이어 캐싱을 위해 매니페스트만 먼저 복사 후 더미 빌드 수행
COPY Cargo.toml Cargo.lock* ./
RUN set -eux; \
    RUST_TARGET="$(cat /tmp/rust_target)"; \
    mkdir -p src; \
    echo "fn main() {}" > src/main.rs; \
    cargo build --release --target "$RUST_TARGET"; \
    cargo clean --release -p hookplayers-backend --target "$RUST_TARGET"; \
    rm -rf src /usr/local/cargo/registry/cache

# 실제 소스 코드 복사 및 릴리즈 빌드
COPY src ./src
RUN set -eux; \
    RUST_TARGET="$(cat /tmp/rust_target)"; \
    cargo build --release --target "$RUST_TARGET"; \
    cp "target/${RUST_TARGET}/release/hookplayers-backend" /app/hookplayers-backend

# =============================================================================
# Stage 2: 초경량 Distroless 런타임 이미지 (RUN 명령이 없어 QEMU가 전혀 필요 없음)
# =============================================================================
FROM gcr.io/distroless/cc-debian12:nonroot AS runtime

WORKDIR /app

COPY --from=builder /app/hookplayers-backend /usr/local/bin/hookplayers-backend

ENV HOST=0.0.0.0 \
    PORT=3000 \
    RUST_LOG=hookplayers_backend=info,tower_http=info

EXPOSE 3000

USER nonroot:nonroot

ENTRYPOINT ["/usr/local/bin/hookplayers-backend"]
