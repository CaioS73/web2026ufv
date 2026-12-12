defmodule Plantaria.Plants.Plant do
  @moduledoc """
  A user's plant. One plant per user.

  The columns `water`, `nutrients` and `light` are the plant's raw stats. All
  rules about how they change live in `Plantaria.Plants.Stats`.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias Plantaria.Accounts.User

  schema "plants" do
    field :name, :string, default: "My plant"
    field :size, :float, default: 1.0
    field :water, :integer, default: 50
    field :nutrients, :integer, default: 50
    field :light, :integer, default: 50
    field :last_tick_at, :utc_datetime

    belongs_to :user, User

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset for user-editable attributes only.
  """
  def changeset(plant, attrs) do
    plant
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> validate_length(:name, max: 40)
  end

  @doc """
  Changeset used when creating a plant for a user.

  Stats (water/nutrients/light) and size come from the schema defaults; only the
  name is user-supplied. `last_tick_at` is set to now so the plant starts fresh.
  """
  def seed_changeset(user_id, name) do
    %__MODULE__{}
    |> changeset(%{name: name})
    |> put_change(:user_id, user_id)
    |> put_change(:last_tick_at, DateTime.utc_now() |> DateTime.truncate(:second))
    |> unique_constraint(:user_id, name: :plants_user_id_index)
  end

  @doc "The stats as a plain map, shaped for `Plantaria.Plants.Stats`."
  def stats(%__MODULE__{water: w, nutrients: n, light: l}) do
    %{water: w, nutrients: n, light: l}
  end
end
