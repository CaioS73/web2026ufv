defmodule Plantaria.Repo do
  use Ecto.Repo,
    otp_app: :plantaria,
    adapter: Ecto.Adapters.Postgres
end
