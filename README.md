# Watchdog for Elixir

[![GitHub v0.1.1](https://img.shields.io/badge/GitHub-v0.1.1-24292f)](https://github.com/watchdogio/watchdog-elixir/releases/tag/v0.1.1)

Use a small client struct with OTP’s JSON encoder, TLS verification and HTTP client. No external dependencies.

## Install

[Download the v0.1.1 source](https://github.com/watchdogio/watchdog-elixir/archive/refs/tags/v0.1.1.zip) or see [Development](#development) for local setup. For current registry availability, check the [release notes](https://github.com/watchdogio/watchdog-elixir/releases/tag/v0.1.1).

Use Elixir 1.18+ with Erlang/OTP 27+ and trusted CA certificates. Add this entry to `deps/0` in `mix.exs` and run `mix deps.get`.

```elixir
{:watchdog_tracker, "~> 0.1.1"}
```

## Record a view and an action

Use your public site ID and your own [first-party HTTPS endpoint](https://watchdog.io/docs/first-party#wire-contract-for-any-server). Keep the proxy key on the server. Run these calls only after consent.

```elixir
client = WatchdogTracker.new("https://example.org/insights", "wd_YOUR_SITE_ID")
view = WatchdogTracker.pageview(client, "/catalog")
action = WatchdogTracker.track(client, "SortChanged", "/catalog", %{"sort" => "price"})
```

Match on `{:ok, 202}` for acceptance, `{:ok, status}` for other HTTP statuses, or `{:error, :unknown}` for a transport failure. Validation raises `ArgumentError`. Use JSON-encodable maps with unique string keys. The one-off form is `WatchdogTracker.send_event(endpoint, site, name, path, props)`.

### Phoenix and OTP

Calls block the current process. To isolate work, add `{Task.Supervisor, name: MyApp.Events}` to your application's supervision tree. Start a task after the user action succeeds.

```elixir
Task.Supervisor.start_child(MyApp.Events, fn ->
  WatchdogTracker.track(client, "SortChanged", "/catalog", %{"sort" => "price"})
end)
```

This is best-effort delivery. A task can be lost on shutdown. Use your browser integration for visitor attribution.

## What gets counted

Send one `pageview` per visible screen change. A custom action such as `SortChanged` counts separately and does not extend the five-minute online window. Use stable paths like `/catalog` without queries, fragments or customer IDs. Properties are stored in your archive. Leave personal information out.

Names must be nonblank and fit in 80 UTF-8 bytes. Paths start with `/` and fit in 1,024 bytes. Serialized properties have a 2,048-byte limit. The entire request must fit in 32,768 bytes.

| Result | How to handle it |
| --- | --- |
| 202 | Accepted. Check the screen or action in Real-time. |
| 204 | Dropped. Do not retry. |
| 400 or 413 | Check field names, types and UTF-8 sizes. |
| 403 or 404 | Check your site ID, proxy route, key and origin policy. |
| Other status or transport failure | Delivery is uncertain. Replaying the event can double count it. |

Requests describe the device making the call. Native apps usually omit `Origin`. For strict websites, use a separate app site with relaxed origins. Never fabricate an origin. For server-side forwarding, follow the [proxy rules](https://watchdog.io/docs/first-party) to preserve visitor attribution. See the [collection guide](https://watchdog.io/docs/native-apps) for the wire format.

## Development

Run `mix format --check-formatted`, `mix test` and `mix hex.build`.

## License

[MIT](https://github.com/watchdogio/watchdog-elixir/blob/v0.1.1/LICENSE) · Copyright 2026 Watchdog.io
