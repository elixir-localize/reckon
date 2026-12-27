defmodule Reckon.CLI.ReaderTest do
  use ExUnit.Case, async: true

  alias Reckon.CLI.Reader

  defp locale(environment) do
    (&Map.get(environment, &1))
    |> Reader.locale()
    |> to_string()
  end

  test "the locale is the one the environment names" do
    assert locale(%{"LANG" => "de_DE.UTF-8"}) == "de-DE"
    assert locale(%{"LANG" => "de_DE.UTF-8", "LC_ALL" => "en_AU.UTF-8"}) == "en-AU"
    assert locale(%{"LANG" => "ja_JP.UTF-8", "LC_ALL" => ""}) == "ja-JP"
  end

  test "an environment with no language that is read is English" do
    for environment <- [%{}, %{"LANG" => "C"}, %{"LANG" => "POSIX"}, %{"LANG" => "it_IT.UTF-8"}] do
      assert "en" <> _territory = locale(environment)
    end
  end

  test "the zone is the one that TZ names" do
    for said <- ["Asia/Tokyo", ":Asia/Tokyo"] do
      assert Reader.zone(fn "TZ" -> said end) == "Asia/Tokyo"
    end
  end

  @tag :tmp_dir
  test "without one it is the zone that the clock is set to", %{tmp_dir: folder} do
    link = Path.join(folder, "localtime")
    File.ln_s!("/var/db/timezone/zoneinfo/Europe/Berlin", link)

    assert Reader.zone(fn "TZ" -> nil end, link) == "Europe/Berlin"
    assert Reader.zone(fn "TZ" -> "Mars" end, link) == "Europe/Berlin"
    assert Reader.zone(fn "TZ" -> nil end, Path.join(folder, "none")) == nil
  end
end
