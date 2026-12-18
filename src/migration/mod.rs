pub use sea_orm_migration::prelude::*;

mod m20261218_000001_create_player_events_table;

pub struct Migrator;

#[async_trait::async_trait]
impl MigratorTrait for Migrator {
    fn migrations() -> Vec<Box<dyn MigrationTrait>> {
        vec![Box::new(
            m20261218_000001_create_player_events_table::Migration,
        )]
    }
}
