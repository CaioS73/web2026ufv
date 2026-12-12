defmodule Plantaria.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        PlantariaWeb.Telemetry,
        Plantaria.Repo,
        ticker_child(),
        {DNSCluster, query: Application.get_env(:plantaria, :dns_cluster_query) || :ignore},
        {Phoenix.PubSub, name: Plantaria.PubSub},
        # Start a worker by calling: Plantaria.Worker.start_link(arg)
        # {Plantaria.Worker, arg},
        # Start to serve requests, typically the last entry
        PlantariaWeb.Endpoint
      ]
      |> Enum.reject(&is_nil/1)

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Plantaria.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # The ticker only runs outside the test environment; tests start their own
  # with a short interval when they need it.
  defp ticker_child do
    if Application.get_env(:plantaria, :start_ticker, true) do
      Plantaria.Plants.Ticker
    end
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    PlantariaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
