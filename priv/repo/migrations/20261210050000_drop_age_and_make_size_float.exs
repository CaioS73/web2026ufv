defmodule Plantaria.Repo.Migrations.DropAgeAndMakeSizeFloat do
  use Ecto.Migration

  def change do
    alter table(:plants) do
      remove :age
      modify :size, :float, from: :integer, default: 1.0
    end
  end
end
