defmodule WatchdogTrackerTest do
  use ExUnit.Case

  test "builds a single action" do
    body = WatchdogTracker.payload("wd_demo", "Buy", "/shop", %{"size" => "S"})

    assert %{"site" => "wd_demo", "events" => [%{"props" => %{"size" => "S"}}]} =
             :json.decode(body)
  end

  test "rejects invalid inputs" do
    assert_raise ArgumentError, fn ->
      WatchdogTracker.payload("wd_demo", String.duplicate("é", 41), "/")
    end

    assert_raise ArgumentError, fn -> WatchdogTracker.payload("wd_demo", "Buy", "/?x") end

    assert_raise ArgumentError, fn ->
      WatchdogTracker.send_event("http://example.org", "wd_demo", "Buy", "/")
    end
  end

  test "client validates before any delivery" do
    tracker = WatchdogTracker.new("https://example.org/insights", "wd_demo")
    assert_raise ArgumentError, fn -> WatchdogTracker.pageview(tracker, "/#private") end

    assert_raise ArgumentError, fn ->
      WatchdogTracker.track(tracker, "Sort", "/", %{x: String.duplicate("a", 2048)})
    end

    assert_raise ArgumentError, fn -> WatchdogTracker.new("https://user@example.org", "site") end
    assert_raise ArgumentError, fn -> WatchdogTracker.new("https://example.org", "") end
  end
end
