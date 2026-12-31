# A module for each language at each clock, so that they are run at the same time.
for locale <- Reckon.JoinedDays.locales(),
    {now, clock} <- Enum.with_index(Reckon.JoinedDays.clocks()) do
  name = locale |> Atom.to_string() |> String.capitalize()

  defmodule Module.concat(["Reckon.JoinedTimes#{name}#{clock}Test"]) do
    use ExUnit.Case, async: true

    alias Reckon.JoinedTimes

    # Every line of a language is read, which takes a while where cores are few.
    @moduletag timeout: 1_800_000

    @locale locale
    @moduletag language: locale, laws: locale
    @now now

    test "times with no day are read in every phrase in #{locale} at #{now}" do
      assert JoinedTimes.wrong_times(@locale, @now) == []
    end

    test "a time is read on every kind of day in #{locale} at #{now}" do
      assert JoinedTimes.wrong_moments(@locale, @now) == []
    end

    test "two times are read on every kind of day in #{locale} at #{now}" do
      assert JoinedTimes.wrong_pairs(@locale, @now) == []
    end

    test "two moments are joined to each other in #{locale} at #{now}" do
      assert JoinedTimes.wrong_two_moments(@locale, @now) == []
    end

    test "days that come round have every time in #{locale} at #{now}" do
      assert JoinedTimes.wrong_repeats(@locale, @now) == []
    end

    test "two bare hours are read on every kind of day in #{locale} at #{now}" do
      assert JoinedTimes.wrong_hours(@locale, @now) == []
    end

    test "one side of a time is read on every kind of day in #{locale} at #{now}" do
      assert JoinedTimes.wrong_sides(@locale, @now) == []
    end
  end
end
