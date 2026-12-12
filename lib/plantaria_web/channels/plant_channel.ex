defmodule PlantariaWeb.PlantChannel do
  @moduledoc """
  Real-time channel for a user's plant.

  Any client that joins `plant:<user_id>` receives an initial `"plant:state"`
  push with the current stats, then a push on every change (actions, decay,
  growth). The LiveView garden subscribes to the same PubSub topic directly;
  this channel is the plain-websocket entry point for the same data.
  """

  use Phoenix.Channel

  alias Plantaria.Plants

  @impl true
  def join("plant:" <> user_id, _payload, socket) do
    with {id, ""} <- Integer.parse(user_id),
         true <- id == socket.assigns.current_user_id do
      Plants.subscribe(id)
      {:ok, state_payload(id), socket}
    else
      _ -> {:error, %{reason: "unauthorized"}}
    end
  end

  @impl true
  def handle_info({:plant, _event}, socket) do
    user_id = socket.assigns.current_user_id
    push(socket, "plant:state", state_payload(user_id))
    {:noreply, socket}
  end

  defp state_payload(user_id) do
    case Plants.get_plant(user_id) do
      {:ok, plant} ->
        %{
          name: plant.name,
          age: Plantaria.Plants.Stats.age(plant.inserted_at),
          size: plant.size,
          water: plant.water,
          nutrients: plant.nutrients,
          light: plant.light
        }

      {:error, :not_found} ->
        %{error: "not_found"}
    end
  end
end
