# A module for each language at each clock, so that they are run at the same time.
for locale <- Reckon.JoinedDays.locales(),
    {now, clock} <- Enum.with_index(Reckon.JoinedDays.clocks()) do
  name = locale |> Atom.to_string() |> String.capitalize()

  defmodule Module.concat(["Reckon.JoinedDays#{name}#{clock}Test"]) do
    use ExUnit.Case, async: true

    alias Reckon.JoinedDays

    # Every line of a language is read, which takes a while where cores are few.
    @moduletag timeout: 1_800_000

    @locale locale
    @moduletag language: locale, laws: locale
    @now now

    test "days that come round are joined to each other in #{locale} at #{now}" do
      assert JoinedDays.wrong_repeats(@locale, @now) == []
    end

    test "three days that come round are joined in #{locale} at #{now}" do
      assert JoinedDays.wrong_lists(@locale, @now) == []
    end

    test "single days are joined to each other in #{locale} at #{now}" do
      assert JoinedDays.wrong_days(@locale, @now) == []
    end

    if clock == 0 do
      test "a line in #{locale} that can mean two things is refused" do
        assert JoinedDays.unrefused(@locale) == []
      end
    end
  end
end
