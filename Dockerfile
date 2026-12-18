# syntax=docker/dockerfile:1

# 빌더 레이어 없이 사전 컴파일된 바이너리만 패키징 (Ubuntu 24.04 glibc 2.39 호환 Debian 13 glibc 2.41 런타임)
FROM gcr.io/distroless/cc-debian13:nonroot

ARG TARGETARCH

WORKDIR /app

COPY --chmod=0755 bin/${TARGETARCH:-amd64}/hookplayers-backend /usr/local/bin/hookplayers-backend

ENV HOST=0.0.0.0 \
    PORT=3000 \
    RUST_LOG=hookplayers_backend=info,tower_http=info

EXPOSE 3000

USER nonroot:nonroot

ENTRYPOINT ["/usr/local/bin/hookplayers-backend"]
