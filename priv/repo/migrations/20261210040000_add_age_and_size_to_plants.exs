defmodule Plantaria.Repo.Migrations.AddAgeAndSizeToPlants do
  use Ecto.Migration

  def change do
    alter table(:plants) do
      add :age, :integer, null: false, default: 0
      add :size, :integer, null: false, default: 1
    end
  end
end
