defmodule WatchdogTracker do
  @moduledoc """
  Track a screen or an action through a first-party Watchdog endpoint.

  Calls block the current process until the response arrives. A 202 status is
  accepted and a 204 is dropped. Transport errors leave delivery unknown.
  """

  @enforce_keys [:endpoint, :site]
  defstruct [:endpoint, :site]
  @opaque t :: %__MODULE__{endpoint: String.t(), site: String.t()}
  @type result :: {:ok, non_neg_integer()} | {:error, :unknown}

  @doc "Create reusable client configuration without opening a connection."
  @spec new(String.t(), String.t()) :: t()
  def new(endpoint, site) do
    uri = URI.new!(endpoint)

    unless uri.scheme == "https" and uri.host not in [nil, ""] and
             is_nil(uri.userinfo) and is_nil(uri.query) and is_nil(uri.fragment) and
             String.trim(site) != "" and not Regex.match?(~r/\p{Cc}/u, site) do
      raise ArgumentError, "Invalid endpoint or site"
    end

    %__MODULE__{endpoint: endpoint, site: site}
  end

  @doc "Record a visible screen change."
  @spec pageview(t(), String.t()) :: result()
  def pageview(client, path), do: track(client, "pageview", path)

  @doc "Send an action. Properties must be a JSON-encodable map."
  @spec track(t(), String.t(), String.t(), map()) :: result()
  def track(%__MODULE__{endpoint: endpoint, site: site}, name, path, props \\ %{}) do
    deliver(endpoint, payload(site, name, path, props))
  end

  @doc "Encode a validated event as JSON without sending it."
  def payload(site, name, path, props \\ %{}) do
    unless String.trim(site) != "" and String.trim(name) != "" and byte_size(name) <= 80 and
             String.starts_with?(path, "/") and byte_size(path) <= 1024 and
             not String.contains?(path, ["?", "#"]) and
             not Regex.match?(~r/\p{Cc}/u, name <> path) and is_map(props) and
             not is_struct(props) and
             IO.iodata_length(:json.encode(props)) <= 2048 do
      raise ArgumentError, "Invalid event"
    end

    event = %{name: name, path: path, props: props}
    body = IO.iodata_to_binary(:json.encode(%{site: site, events: [event]}))
    if byte_size(body) > 32768, do: raise(ArgumentError, "Batch too large")
    body
  end

  @doc "Send a single event without keeping a client."
  def send_event(endpoint, site, name, path, props \\ %{}) do
    new(endpoint, site) |> track(name, path, props)
  end

  defp deliver(endpoint, body) do
    headers = [{~c"user-agent", ~c"WatchdogElixir/1"}]
    request = {String.to_charlist(endpoint), headers, ~c"text/plain;charset=UTF-8", body}

    ssl = [
      verify: :verify_peer,
      cacerts: :public_key.cacerts_get(),
      customize_hostname_check: [match_fun: :public_key.pkix_verify_hostname_match_fun(:https)]
    ]

    options = [ssl: ssl, connect_timeout: 5_000, timeout: 10_000, autoredirect: false]

    case :httpc.request(:post, request, options, []) do
      {:ok, {{_, status, _}, _, _}} -> {:ok, status}
      {:error, _} -> {:error, :unknown}
    end
  end
end
