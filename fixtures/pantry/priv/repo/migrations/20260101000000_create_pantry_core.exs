defmodule Pantry.Repo.Migrations.CreatePantryCore do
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

    create table(:recipes) do
      add :title, :string, null: false
      add :description, :text
      add :servings, :integer, null: false
      add :prep_minutes, :integer
      add :notes, :text
      add :steps, :text
      add :checklist, :text, null: false, default: ""
      add :equipment, :text, null: false, default: ""
      add :pairings, :text, null: false, default: ""
      add :visibility, :string, null: false, default: "private"
      add :archived_at, :utc_datetime
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:recipes, [:user_id])

    create table(:ingredients) do
      add :name, :string, null: false
      add :amount, :string
      add :position, :integer, null: false, default: 0
      add :recipe_id, references(:recipes, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:ingredients, [:recipe_id])

    create table(:recipe_comments) do
      add :body, :string, null: false
      add :recipe_id, references(:recipes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:recipe_comments, [:recipe_id])
  end
end
