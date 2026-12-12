defmodule Plantaria.PlantsTest do
  use Plantaria.DataCase, async: true

  alias Plantaria.Accounts
  alias Plantaria.Plants

  defp user_fixture do
    {:ok, user} =
      Accounts.register_user(%{
        email: "user#{System.unique_integer([:positive])}@example.com",
        password: "validpassword123"
      })

    user
  end

  describe "create_plant/2" do
    test "creates a plant with middling stats and size 1" do
      user = user_fixture()
      assert {:ok, plant} = Plants.create_plant(user.id)
      assert plant.user_id == user.id
      assert plant.size == 1.0
      assert %{water: 50, nutrients: 50, light: 50} = Plants.Plant.stats(plant)
    end

    test "one plant per user" do
      user = user_fixture()
      {:ok, _} = Plants.create_plant(user.id)
      assert {:error, changeset} = Plants.create_plant(user.id)
      assert errors_on(changeset).user_id
    end
  end

  describe "ensure_plant/2" do
    test "creates a plant if the user has none" do
      user = user_fixture()
      assert {:ok, plant} = Plants.ensure_plant(user.id)
      assert plant.user_id == user.id
    end

    test "returns the existing plant" do
      user = user_fixture()
      {:ok, first} = Plants.ensure_plant(user.id)
      {:ok, again} = Plants.ensure_plant(user.id)
      assert first.id == again.id
    end
  end

  describe "apply_action/2" do
    test "watering raises the water stat" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      {:ok, watered} = Plants.apply_action(user.id, :water)
      assert watered.water > plant.water
    end

    test "fertilizing raises nutrients" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      {:ok, fed} = Plants.apply_action(user.id, :fertilize)
      assert fed.nutrients > plant.nutrients
    end

    test "broadcasts an update" do
      user = user_fixture()
      {:ok, _plant} = Plants.ensure_plant(user.id)
      Plants.subscribe(user.id)
      assert {:ok, _} = Plants.apply_action(user.id, :sun)
      assert_receive {:plant, :updated}
    end

    test "returns not_found for a user without a plant" do
      user = user_fixture()
      assert {:error, :not_found} = Plants.apply_action(user.id, :water)
    end
  end

  describe "rename_plant/2" do
    test "renames the plant" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      assert {:ok, renamed} = Plants.rename_plant(plant, %{"name" => "Fern"})
      assert renamed.name == "Fern"
    end

    test "rejects too-long names" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      assert {:error, _} = Plants.rename_plant(plant, %{"name" => String.duplicate("x", 41)})
    end
  end

  describe "delete_plant/1" do
    test "deletes the plant" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      assert {:ok, _} = Plants.delete_plant(plant)
      assert {:error, :not_found} = Plants.get_plant(user.id)
    end
  end

  describe "advance on read / tick_all" do
    test "reading the plant decay after 15 minutes" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      stale!(plant, minutes_ago(15))

      {:ok, refreshed} = Plants.get_plant(user.id)
      assert refreshed.water == 38
    end

    test "reading the plant grows size after an hour" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      stale!(plant, minutes_ago(60))

      {:ok, refreshed} = Plants.get_plant(user.id)
      assert refreshed.size > 1.0
    end

    test "tick_all advances and broadcasts" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      stale!(plant, minutes_ago(15))

      Plants.subscribe(user.id)
      Plants.tick_all()

      assert_receive {:plant, :advanced}
      {:ok, refreshed} = Plants.get_plant(user.id)
      assert refreshed.water == 38
    end

    test "no change within the same interval" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)
      {:ok, again} = Plants.get_plant(user.id)
      assert again.water == plant.water
      assert again.size == plant.size
    end
  end

  describe "simulate_tick/2" do
    test "each 15-minute simulation costs exactly one interval of decay" do
      user = user_fixture()
      {:ok, plant} = Plants.ensure_plant(user.id)

      {:ok, first} = Plants.simulate_tick(user.id, 15)
      assert first.water == plant.water - 12

      {:ok, second} = Plants.simulate_tick(user.id, 15)
      assert second.water == plant.water - 24
    end

    test "returns not_found for a user without a plant" do
      user = user_fixture()
      assert {:error, :not_found} = Plants.simulate_tick(user.id, 15)
    end
  end

  defp stale!(plant, last_tick_at) do
    plant
    |> Ecto.Changeset.change(last_tick_at: last_tick_at)
    |> Repo.update!()
  end

  defp minutes_ago(m) do
    DateTime.utc_now() |> DateTime.add(-m * 60, :second) |> DateTime.truncate(:second)
  end
end
