use axum::{
    extract::State,
    http::StatusCode,
    response::IntoResponse,
    routing::{get, post},
    Json, Router,
};
use sea_orm::{ActiveModelTrait, DatabaseConnection, Set};
use serde_json::{json, Value};

use crate::entity::player_event;

#[derive(Clone)]
pub struct AppState {
    pub db: DatabaseConnection,
}

pub fn create_router(state: AppState) -> Router {
    Router::new()
        .route("/health", get(health_check))
        .route("/playerevent", post(create_player_event))
        .with_state(state)
}

/// GET /health
/// 서버 생존 여부를 확인하여 200 OK를 반환합니다.
async fn health_check() -> impl IntoResponse {
    (StatusCode::OK, Json(json!({ "status": "ok" })))
}

/// POST /playerevent
/// 임의의 JSON 객체를 받아 PostgreSQL의 jsonb 컬럼(payload)에 저장합니다.
async fn create_player_event(
    State(state): State<AppState>,
    Json(payload): Json<Value>,
) -> Result<impl IntoResponse, (StatusCode, Json<Value>)> {
    if !payload.is_object() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(json!({
                "error": "Request body must be a JSON object"
            })),
        ));
    }

    let event = player_event::ActiveModel {
        payload: Set(payload),
        ..Default::default()
    };

    let saved = event.insert(&state.db).await.map_err(|err| {
        tracing::error!("Failed to insert player event: {}", err);
        (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(json!({
                "error": "Failed to store player event"
            })),
        )
    })?;

    Ok((StatusCode::CREATED, Json(saved)))
}
