defmodule WatchdogTracker.MixProject do
  use Mix.Project

  def project do
    [
      app: :watchdog_tracker,
      version: "0.1.1",
      elixir: "~> 1.18",
      description: "Send first-party analytics events to Watchdog.io with OTP 27+",
      package: [
        licenses: ["MIT"],
        files: ~w(lib mix.exs README.md LICENSE),
        links: %{"GitHub" => "https://github.com/watchdogio/watchdog-elixir"}
      ]
    ]
  end

  def application, do: [extra_applications: [:inets, :ssl, :public_key]]
end
