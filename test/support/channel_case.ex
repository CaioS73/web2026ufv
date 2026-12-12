defmodule PlantariaWeb.ChannelCase do
  @moduledoc """
  Test case for channel tests. Sets up the SQL sandbox like `DataCase` and
  imports `Phoenix.ChannelTest`, so tests can join channels and assert pushes.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      import Phoenix.ChannelTest
      import PlantariaWeb.ChannelCase
      import Plantaria.DataCase, only: [errors_on: 1]

      @endpoint PlantariaWeb.Endpoint
    end
  end

  setup tags do
    Plantaria.DataCase.setup_sandbox(tags)
    :ok
  end
end
