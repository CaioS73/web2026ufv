defmodule Plantaria.Plants do
  @moduledoc """
  The plants context: persistence and side effects for a user's plant.

  Business rules themselves live in `Plantaria.Plants.Stats` (pure). This module
  loads a plant, advances it with the rules (time decay and size growth),
  persists the result and broadcasts the change so every open tab updates live.
  """

  alias Plantaria.Plants.{Plant, Stats}
  alias Plantaria.Repo

  @pubsub Plantaria.PubSub

  @doc "Fetches a user's plant, advancing it (decay + growth) first."
  def get_plant(user_id) do
    case Repo.get_by(Plant, user_id: user_id) do
      nil -> {:error, :not_found}
      plant -> {:ok, advance(plant)}
    end
  end

  @doc "Ensures the user has a plant, creating a fresh seed if missing."
  def ensure_plant(user_id, attrs \\ %{}) do
    case get_plant(user_id) do
      {:ok, plant} ->
        {:ok, plant}

      {:error, :not_found} ->
        create_plant(user_id, attrs)
    end
  end

  @doc "Creates a plant for the user. Fails if they already have one."
  def create_plant(user_id, attrs \\ %{}) do
    name = Map.get(attrs, "name", "My plant")

    Plant.seed_changeset(user_id, name)
    |> Repo.insert()
    |> broadcast_result(:created)
  end

  @doc "Renames the plant."
  def rename_plant(%Plant{} = plant, attrs) do
    plant
    |> Plant.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Applies `action` (`:water | :fertilize | :sun`) to the user's plant.

  The plant is advanced first, so the boost lands on the current state.
  """
  def apply_action(user_id, action) when action in [:water, :fertilize, :sun] do
    with {:ok, plant} <- get_plant(user_id) do
      new_stats = Stats.apply_action(Plant.stats(plant), action)
      update_plant(plant, new_stats, plant.size, :updated)
    end
  end

  @doc """
  Forces a time advance as if `minutes` more minutes had passed since the
  plant's last advance, then applies it exactly once.

  Used by the "Simulate decay" button for demonstrations.
  """
  def simulate_tick(user_id, minutes \\ 15) do
    case Repo.get_by(Plant, user_id: user_id) do
      nil ->
        {:error, :not_found}

      plant ->
        now = DateTime.utc_now() |> DateTime.truncate(:second)
        boundary = DateTime.add(plant.last_tick_at, -minutes * 60, :second)

        plant
        |> Ecto.Changeset.change(last_tick_at: boundary)
        |> Repo.update()
        |> case do
          {:ok, stale} -> {:ok, advance(stale, now)}
          other -> other
        end
    end
  end

  @doc "Deletes the user's plant."
  def delete_plant(%Plant{} = plant) do
    plant
    |> Repo.delete()
    |> case do
      {:ok, deleted} ->
        broadcast(deleted.user_id, :deleted)
        {:ok, deleted}

      other ->
        other
    end
  end

  @doc """
  Advances every plant (decay + growth) and broadcasts the ones that changed.

  Called periodically by `Plantaria.Plants.Ticker`.
  """
  def tick_all(now \\ DateTime.utc_now() |> DateTime.truncate(:second)) do
    Plant
    |> Repo.all()
    |> Enum.map(&advance(&1, now))
  end

  # Applies decay and growth since `last_tick_at`, persisting only if changed.
  defp advance(plant, now \\ DateTime.utc_now() |> DateTime.truncate(:second)) do
    new_stats = Stats.decay(Plant.stats(plant), plant.last_tick_at, now)
    # Growth is judged on the decayed stats, so a plant that withered during
    # the gap does not grow as if it were healthy.
    new_size = Stats.growth(plant.size, new_stats, plant.last_tick_at, now)

    if changed?(plant, new_stats, new_size) do
      {:ok, updated} = update_plant(plant, new_stats, new_size, :advanced, now)
      updated
    else
      plant
    end
  end

  defp changed?(plant, stats, size) do
    stats.water != plant.water or stats.nutrients != plant.nutrients or
      stats.light != plant.light or size != plant.size
  end

  defp update_plant(
         plant,
         stats,
         size,
         event,
         now \\ DateTime.utc_now() |> DateTime.truncate(:second)
       ) do
    plant
    |> Ecto.Changeset.change(
      water: stats.water,
      nutrients: stats.nutrients,
      light: stats.light,
      size: size,
      last_tick_at: now
    )
    |> Repo.update()
    |> broadcast_result(event)
  end

  defp broadcast_result(result, event) do
    case result do
      {:ok, plant} ->
        broadcast(plant.user_id, event)
        {:ok, plant}

      other ->
        other
    end
  end

  @doc "Subscribes the caller to updates for a user's plant."
  def subscribe(user_id), do: Phoenix.PubSub.subscribe(@pubsub, topic(user_id))

  defp broadcast(user_id, event) do
    Phoenix.PubSub.broadcast(@pubsub, topic(user_id), {:plant, event})
  end

  defp topic(user_id), do: "plant:#{user_id}"
end
