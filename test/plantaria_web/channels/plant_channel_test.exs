defmodule PlantariaWeb.PlantChannelTest do
  use PlantariaWeb.ChannelCase, async: true

  import Plantaria.AccountsFixtures

  alias Plantaria.Plants

  setup do
    user = user_fixture()
    Plants.ensure_plant(user.id)
    %{user: user}
  end

  defp socket_for(user) do
    Phoenix.ChannelTest.socket(PlantariaWeb.UserSocket, "user_socket:#{user.id}", %{
      current_user_id: user.id
    })
  end

  test "joins the user's own channel and gets the current state", %{user: user} do
    {:ok, reply, _socket} =
      socket_for(user) |> subscribe_and_join(PlantariaWeb.PlantChannel, "plant:#{user.id}")

    assert reply.water == 50
    assert reply.nutrients == 50
    assert reply.light == 50
    assert reply.size == 1.0
    assert reply.age == "just planted"
  end

  test "refuses to join another user's channel", %{user: user} do
    other = user_fixture()

    assert {:error, %{reason: "unauthorized"}} =
             socket_for(other)
             |> subscribe_and_join(PlantariaWeb.PlantChannel, "plant:#{user.id}")
  end

  test "rejects a non-numeric topic without crashing", %{user: user} do
    assert {:error, %{reason: "unauthorized"}} =
             socket_for(user)
             |> subscribe_and_join(PlantariaWeb.PlantChannel, "plant:not-a-number")
  end

  test "pushes a new state when the plant changes", %{user: user} do
    {:ok, _reply, _socket} =
      socket_for(user) |> subscribe_and_join(PlantariaWeb.PlantChannel, "plant:#{user.id}")

    {:ok, _plant} = Plants.apply_action(user.id, :water)

    assert_push "plant:state", %{water: water}
    assert water > 50
  end
end
