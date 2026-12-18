defmodule Watchdog do
  def payload(site, name, path, props \\ %{}) do
    unless String.trim(site) != "" and String.trim(name) != "" and byte_size(name) <= 80 and
             String.starts_with?(path, "/") and byte_size(path) <= 1024 and
             not String.contains?(path, ["?", "#"]) and
             not Regex.match?(~r/\p{Cc}/u, name <> path) and is_map(props) and
             IO.iodata_length(:json.encode(props)) <= 2048 do
      raise ArgumentError, "Invalid event"
    end

    event = %{name: name, path: path, props: props}
    body = IO.iodata_to_binary(:json.encode(%{site: site, events: [event]}))
    if byte_size(body) > 32768, do: raise(ArgumentError, "Batch too large")
    body
  end

  def send_event(endpoint, site, name, path, props \\ %{}) do
    uri = URI.new!(endpoint)
    unless uri.scheme == "https" and uri.host not in [nil, ""] and
             is_nil(uri.userinfo) and is_nil(uri.query) and is_nil(uri.fragment) do
      raise ArgumentError, "Invalid endpoint"
    end

    headers = [{~c"user-agent", ~c"WatchdogElixir/1"}]
    request = {String.to_charlist(endpoint), headers, ~c"text/plain;charset=UTF-8",
               payload(site, name, path, props)}
    ssl = [verify: :verify_peer, cacerts: :public_key.cacerts_get(),
           customize_hostname_check: [match_fun: :public_key.pkix_verify_hostname_match_fun(:https)]]
    options = [ssl: ssl, timeout: 10_000, autoredirect: false]

    case :httpc.request(:post, request, options, []) do
      {:ok, {{_, status, _}, _, _}} -> {:ok, status}
      {:error, _} -> {:error, :unknown}
    end
  end
end
