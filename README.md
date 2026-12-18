# hookplayers-backend

Rust 기반의 경량·고성능 웹 API 서버 프로젝트입니다.

## 기술 스택

- **Web Framework**: [Axum `0.8`](https://github.com/tokio-rs/axum) — Tokio 기반의 가볍고 빠른 비동기 웹 프레임워크
- **ORM & Migration**: [SeaORM `1.1`](https://www.sea-ql.org/SeaORM/) (`sqlx-postgres` + `runtime-tokio-rustls`) — 순수 Rust 비동기 ORM 및 PostgreSQL `JSONB` 기본 지원, 서버 시작 시 자동 마이그레이션 수행
- **Database**: PostgreSQL

## 엔드포인트

### 1. `GET /health`
서버 생존 여부를 반환합니다.
- **Response**: `200 OK`
```json
{
  "status": "ok"
}
```

### 2. `POST /playerevent`
임의의 JSON 객체를 요청 바디로 받아 PostgreSQL `player_events` 테이블의 `payload`(`JSONB`) 컬럼에 저장합니다.
- **Request Body**: 임의의 JSON 객체 (`{ ... }`)
```bash
curl -X POST http://localhost:3000/playerevent \
  -H "Content-Type: application/json" \
  -d '{"player_id": "user_123", "event_type": "level_up", "level": 10}'
```
- **Response**: `201 Created`
```json
{
  "id": 1,
  "payload": {
    "event_type": "level_up",
    "level": 10,
    "player_id": "user_123"
  },
  "created_at": "2026-12-18T14:25:00.000000+00:00"
}
```

## 실행 방법

### 로컬 Cargo 빌드 및 Docker 패키징 실행
`Dockerfile`은 빌드 속도 최적화를 위해 사전 컴파일된 바이너리(`bin/<arch>/hookplayers-backend`)만 패키징합니다.

```bash
# 1. 로컬 릴리즈 바이너리 빌드
cargo build --release
mkdir -p bin/amd64
cp target/release/hookplayers-backend bin/amd64/hookplayers-backend

# 2. Docker Compose 실행 (PostgreSQL 포함)
docker compose up --build -d
```

### 로컬 Cargo 직접 실행
```bash
cp .env.example .env
cargo run
```
