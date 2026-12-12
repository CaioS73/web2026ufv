defmodule Plantaria.Plants.StatsTest do
  use ExUnit.Case, async: true

  alias Plantaria.Plants.Stats

  @t0 ~U[2026-01-01 12:00:00Z]

  describe "new/0" do
    test "returns middling stats" do
      assert Stats.new() == %{water: 50, nutrients: 50, light: 50}
    end
  end

  describe "apply_action/2" do
    test "water raises hydration" do
      assert Stats.apply_action(Stats.new(), :water).water > 50
    end

    test "fertilize raises nutrients" do
      assert Stats.apply_action(Stats.new(), :fertilize).nutrients > 50
    end

    test "sun raises light" do
      assert Stats.apply_action(Stats.new(), :sun).light > 50
    end

    test "never exceeds 100" do
      stats = %{water: 90, nutrients: 90, light: 90}
      assert Stats.apply_action(stats, :water).water == 100
    end

    test "does not touch other stats" do
      base = %{water: 10, nutrients: 20, light: 30}
      result = Stats.apply_action(base, :fertilize)
      assert result.water == 10
      assert result.light == 30
    end
  end

  describe "decay/3" do
    test "no time passed means no change" do
      stats = Stats.new()
      assert Stats.decay(stats, @t0, @t0) == stats
    end

    test "less than 15 minutes means no change" do
      stats = Stats.new()
      assert Stats.decay(stats, @t0, at(@t0, 899)) == stats
    end

    test "one 15-minute interval costs 12 water, 6 light, 4 nutrients" do
      stats = Stats.new()
      assert Stats.decay(stats, @t0, at(@t0, 900)) == %{water: 38, light: 44, nutrients: 46}
    end

    test "two intervals cost twice as much" do
      stats = Stats.new()
      assert Stats.decay(stats, @t0, at(@t0, 1800)) == %{water: 26, light: 38, nutrients: 42}
    end

    test "never goes below zero" do
      stats = Stats.new()
      decayed = Stats.decay(stats, @t0, at(@t0, 1000 * 3600))
      assert decayed == %{water: 0, nutrients: 0, light: 0}
    end

    test "a past 'to' is a no-op" do
      stats = Stats.new()
      assert Stats.decay(stats, @t0, at(@t0, -900)) == stats
    end
  end

  describe "factor/1" do
    test "a perfect plant grows 1.5x" do
      assert Stats.factor(%{water: 100, nutrients: 100, light: 100}) == 1.5
    end

    test "a dead plant grows 0.5x" do
      assert Stats.factor(%{water: 0, nutrients: 0, light: 0}) == 0.5
    end

    test "middling plant grows at 1.0x" do
      assert Stats.factor(%{water: 50, nutrients: 50, light: 50}) == 1.0
    end
  end

  describe "growth/4" do
    test "no time passed means no growth" do
      assert Stats.growth(1.0, Stats.new(), @t0, @t0) == 1.0
    end

    test "a healthy plant grows faster than an unhealthy one" do
      healthy = %{water: 100, nutrients: 100, light: 100}
      sick = %{water: 0, nutrients: 0, light: 0}

      grown_healthy = Stats.growth(1.0, healthy, @t0, at(@t0, 3600))
      grown_sick = Stats.growth(1.0, sick, @t0, at(@t0, 3600))

      assert grown_healthy > grown_sick
    end

    test "grows by factor per hour" do
      # mean 50 -> factor 1.0 -> +1.0 per hour
      assert Stats.growth(10.0, Stats.new(), @t0, at(@t0, 3600)) == 11.0
    end

    test "never shrinks" do
      current = 500.0
      assert Stats.growth(current, Stats.new(), @t0, at(@t0, -3600)) == current
    end

    test "caps at 100000" do
      assert Stats.growth(99_999.9, %{water: 100, nutrients: 100, light: 100}, @t0, at(@t0, 3600)) ==
               100_000.0
    end
  end

  describe "stage/1" do
    test "all-healthy plant is flowering" do
      assert Stats.stage(%{water: 95, nutrients: 95, light: 95}) == :flowering
    end

    test "middling plant is a seedling" do
      assert Stats.stage(%{water: 60, nutrients: 60, light: 60}) == :seedling
    end

    test "a nearly dead plant is wilting" do
      assert Stats.stage(%{water: 5, nutrients: 40, light: 40}) == :wilting
    end
  end

  describe "age/2" do
    test "just planted" do
      assert Stats.age(@t0, @t0) == "just planted"
    end

    test "hours" do
      assert Stats.age(@t0, at(@t0, 3 * 3600)) == "3 hours"
    end

    test "days" do
      assert Stats.age(@t0, at(@t0, 3 * 86_400)) == "3 days"
    end

    test "months" do
      assert Stats.age(@t0, at(@t0, 65 * 86_400)) == "2 months"
    end

    test "years" do
      assert Stats.age(@t0, at(@t0, 400 * 86_400)) == "1 year"
    end
  end

  defp at(dt, seconds), do: DateTime.add(dt, seconds, :second)
end
