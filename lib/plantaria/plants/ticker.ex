defmodule Plantaria.Plants.Ticker do
  @moduledoc """
  Periodically advances all plants (time decay + size growth).

  Runs every 15 minutes and calls `Plantaria.Plants.tick_all/0`, which
  broadcasts to every affected user so their open tabs update in real time.
  """

  use GenServer

  alias Plantaria.Plants

  @default_interval :timer.minutes(15)

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(opts) do
    interval = Keyword.get(opts, :interval, default_interval())
    schedule(interval)
    {:ok, %{interval: interval}}
  end

  @impl true
  def handle_info(:tick, %{interval: interval} = state) do
    Plants.tick_all()
    schedule(interval)
    {:noreply, state}
  end

  defp schedule(interval), do: Process.send_after(self(), :tick, interval)

  defp default_interval do
    Application.get_env(:plantaria, __MODULE__, [])[:interval] || @default_interval
  end
end
