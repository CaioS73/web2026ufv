defmodule PlantariaWeb.UserSocket do
  @moduledoc """
  WebSocket entry point for the plant channel.

  Authentication is a session token passed as a query param (`?token=...`),
  resolved back to a user. Unauthenticated sockets are rejected.
  """

  use Phoenix.Socket

  alias Plantaria.Accounts

  channel "plant:*", PlantariaWeb.PlantChannel

  @impl true
  def connect(%{"token" => token}, socket, _connect_info) when is_binary(token) do
    case Accounts.get_user_by_session_token(token) do
      nil -> :error
      user -> {:ok, assign(socket, :current_user_id, user.id)}
    end
  end

  def connect(_params, _socket, _connect_info), do: :error

  @impl true
  def id(_socket), do: nil
end
