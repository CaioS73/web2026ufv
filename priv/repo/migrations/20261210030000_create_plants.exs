defmodule Plantaria.Repo.Migrations.CreatePlants do
  use Ecto.Migration

  def change do
    create table(:plants) do
      add :name, :string, null: false, default: "My plant"
      add :water, :integer, null: false, default: 50
      add :nutrients, :integer, null: false, default: 50
      add :light, :integer, null: false, default: 50
      add :last_tick_at, :utc_datetime, null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:plants, [:user_id])
  end
end
