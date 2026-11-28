defmodule Ledger.Repo.Migrations.CreateLedgerCore do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :email, :string, null: false
      add :hashed_password, :string, null: false
      add :role, :string, null: false, default: "cook"

      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])

    create table(:users_tokens) do
      add :token, :binary, null: false
      add :context, :string, null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:users_tokens, [:user_id])
    create unique_index(:users_tokens, [:context, :token])

    create table(:watchlist_items) do
      add :symbol, :string, null: false
      add :notes, :text
      add :position, :integer, null: false, default: 0
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:watchlist_items, [:user_id])
    create unique_index(:watchlist_items, [:user_id, :symbol])
  end
end
