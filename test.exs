Code.require_file("watchdog.ex")
ExUnit.start()

defmodule WatchdogTest do
  use ExUnit.Case

  test "builds a single action" do
    body = Watchdog.payload("wd_demo", "Buy", "/shop", %{"size" => "S"})
    assert %{"site" => "wd_demo", "events" => [%{"props" => %{"size" => "S"}}]} = :json.decode(body)
  end

  test "rejects invalid inputs" do
    assert_raise ArgumentError, fn -> Watchdog.payload("wd_demo", String.duplicate("é", 41), "/") end
    assert_raise ArgumentError, fn -> Watchdog.payload("wd_demo", "Buy", "/?x") end
    assert_raise ArgumentError, fn -> Watchdog.send_event("http://example.org", "wd_demo", "Buy", "/") end
  end
end
