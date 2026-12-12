defmodule Plantaria.Mailer do
  @moduledoc """
  Application mailer.

  In development and test we use Swoosh's local adapter, which stores mail in
  memory instead of sending it, so no SMTP server is required to run or test
  the app.
  """

  use Swoosh.Mailer, otp_app: :plantaria
end
