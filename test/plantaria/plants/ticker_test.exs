defmodule Plantaria.Plants.TickerTest do
  use Plantaria.DataCase, async: false

  alias Plantaria.Plants
  alias Plantaria.Plants.Ticker

  test "periodically advances plants and broadcasts" do
    user = Plantaria.AccountsFixtures.user_fixture()
    {:ok, plant} = Plants.ensure_plant(user.id)
    stale!(plant, 15)

    Plants.subscribe(user.id)

    start_supervised!({Ticker, interval: 50})

    assert_receive {:plant, :advanced}, 1_000

    {:ok, refreshed} = Plants.get_plant(user.id)
    assert refreshed.water < 50
  end

  defp stale!(plant, minutes_ago) do
    at =
      DateTime.utc_now() |> DateTime.add(-minutes_ago * 60, :second) |> DateTime.truncate(:second)

    plant |> Ecto.Changeset.change(last_tick_at: at) |> Repo.update!()
  end
end
