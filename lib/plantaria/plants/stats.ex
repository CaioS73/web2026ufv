defmodule Plantaria.Plants.Stats do
  @moduledoc """
  Pure rules for a plant's state.

  Everything here is a pure function: no DB access, no time reads, no side
  effects. Callers pass timestamps in, so behaviour is fully deterministic and
  trivially testable.

  A plant has three stats, each in `0..100`:

    * `:water`     - hydration
    * `:nutrients` - fertilizer
    * `:light`     - sunlight

  Stats decay over time and actions raise them. The plant's `size` only ever
  grows, at a rate that depends on how healthy the plant is. Age is not stored:
  it is derived from the plant's `created_at` timestamp.
  """

  @type t :: %{
          water: non_neg_integer(),
          nutrients: non_neg_integer(),
          light: non_neg_integer()
        }

  @type action :: :water | :fertilize | :sun

  @max 100
  @min 0

  @decay_interval_seconds 15 * 60

  # Points lost per 15-minute decay interval.
  @decay_per_interval %{water: 12, nutrients: 4, light: 6}

  # Points gained per action.
  @boost %{water: 40, nutrients: 30, light: 35}

  @actions Map.keys(@boost)

  # Size grows up to this many "cubic metres".
  @max_size 100_000.0

  # Base growth per hour, multiplied by the health factor (0.5..1.5).
  @growth_per_hour 1.0

  @doc "List of valid action atoms."
  @spec actions() :: [action()]
  def actions, do: @actions

  @doc """
  A fresh seed has middling stats.
  """
  @spec new() :: t()
  def new, do: %{water: 50, nutrients: 50, light: 50}

  @doc """
  Applies `action` to `stats`, clamped to `0..100`.
  """
  @spec apply_action(t(), action()) :: t()
  def apply_action(stats, :water), do: bump(stats, :water)
  def apply_action(stats, :fertilize), do: bump(stats, :nutrients)
  def apply_action(stats, :sun), do: bump(stats, :light)

  defp bump(stats, key) do
    Map.update!(stats, key, &clamp(&1 + Map.fetch!(@boost, key)))
  end

  @doc """
  Applies time decay to `stats` for every whole 15-minute interval between
  `from` and `to`. Returns `stats` unchanged when `to` is not after `from`.

  Water costs 12, light 6 and nutrients 4 per interval, clamped at 0.
  """
  @spec decay(t(), DateTime.t(), DateTime.t()) :: t()
  def decay(stats, %DateTime{} = from, %DateTime{} = to) do
    intervals = whole_intervals(from, to)

    if intervals == 0 do
      stats
    else
      Enum.reduce(stats, stats, fn {key, value}, acc ->
        lost = Map.fetch!(@decay_per_interval, key) * intervals
        Map.put(acc, key, clamp(value - lost))
      end)
    end
  end

  @doc """
  Grows `size` for the whole hours between `from` and `to`.

  The growth per hour is `#{@growth_per_hour} * factor`, where `factor` is
  `0.5 + mean(stats) / 100` (so 0.5 for a dead plant, 1.5 for a perfect one).
  The result is capped at `#{trunc(@max_size)}` and never decreases.
  """
  @spec growth(float(), t(), DateTime.t(), DateTime.t()) :: float()
  def growth(size, stats, %DateTime{} = from, %DateTime{} = to) do
    hours = whole_hours(from, to)

    if hours == 0 do
      size
    else
      size + @growth_per_hour * factor(stats) * hours
    end
    |> min(@max_size)
    |> max(size)
  end

  @doc "The growth multiplier in 0.5..1.5 for the current stats."
  @spec factor(t()) :: float()
  def factor(stats), do: 0.5 + mean(stats) / 100

  @doc "Growth stage derived from the average of the three stats."
  @spec stage(t()) :: :seed | :sprout | :seedling | :mature | :flowering | :wilting
  def stage(stats) do
    cond do
      low?(stats, 15) -> :wilting
      mean(stats) < 25 -> :seed
      mean(stats) < 50 -> :sprout
      mean(stats) < 70 -> :seedling
      mean(stats) < 90 -> :mature
      true -> :flowering
    end
  end

  @doc "Overall health in 0..100: the mean of the stats, tagged with its stage."
  @spec health(t()) :: %{score: integer(), stage: atom()}
  def health(stats), do: %{score: mean(stats), stage: stage(stats)}

  @doc """
  Human-readable age for a plant created at `created_at`, measured to `now`.

  Picks the largest whole unit: years, then months, then days, then hours.
  """
  @spec age(DateTime.t(), DateTime.t()) :: String.t()
  def age(%DateTime{} = created_at, %DateTime{} = now \\ DateTime.utc_now()) do
    seconds = max(DateTime.diff(now, created_at, :second), 0)
    hours = div(seconds, 3600)
    days = div(hours, 24)
    months = div(days, 30)
    years = div(days, 365)

    cond do
      years > 0 -> plural(years, "year")
      months > 0 -> plural(months, "month")
      days > 0 -> plural(days, "day")
      hours > 0 -> plural(hours, "hour")
      true -> "just planted"
    end
  end

  defp plural(n, word), do: "#{n} #{word}#{if n == 1, do: "", else: "s"}"

  defp mean(%{water: w, nutrients: n, light: l}), do: div(w + n + l, 3)

  defp low?(stats, threshold) do
    stats.water < threshold or stats.nutrients < threshold or stats.light < threshold
  end

  defp clamp(value), do: value |> max(@min) |> min(@max)

  defp whole_hours(from, to), do: div(positive_seconds(from, to), 3600)

  defp whole_intervals(from, to), do: div(positive_seconds(from, to), @decay_interval_seconds)

  defp positive_seconds(from, to) do
    diff = DateTime.diff(to, from, :second)
    if diff > 0, do: diff, else: 0
  end
end
