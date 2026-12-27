defmodule Reckon.ClockTest do
  # Traces the functions that read the machine's clock, which every process
  # shares.
  use ExUnit.Case, async: false

  # Every phrase of a language is read, which takes a while where cores are few.
  @moduletag timeout: 600_000

  # A sheet has one moment, the one it is given. A line that asks the machine for
  # another is right on most days and wrong for a reader whose day is not the
  # server's, so nothing the grammar says may ask.

  import Reckon.Answers, only: [assert_answers: 1]

  alias Reckon.{Grammar, Sheet}

  @now ~U[2026-06-15 09:00:00Z]
  @clocks [{Date, :utc_today, 1}, {DateTime, :utc_now, 0}, {DateTime, :utc_now, 1}]

  setup do
    Enum.each(@clocks, &:erlang.trace_pattern(&1, true, [:local]))
    on_exit(fn -> Enum.each(@clocks, &:erlang.trace_pattern(&1, false, [:local])) end)
  end

  for locale <- Grammar.languages() do
    test "no #{locale} phrase asks the machine what day it is" do
      phrases = phrases(unquote(locale))

      assert asks_the_clock(phrases, unquote(locale)) == []
    end
  end

  test "a time beside one in a zone" do
    phrases = ["6pm GMT+2 to 8pm", "8pm to 6pm GMT-5", "9am to 5pm GMT+2"]

    assert asks_the_clock(phrases, :en) == []
  end

  test "a read of the clock is seen" do
    assert read_clocks(fn -> Date.utc_today() end) != []
  end

  test "a year of two digits is near the sheet's own" do
    assert_answers([{:en, "days from 6/5/27 to 6/7/27", "2 days"}])

    [line] = Sheet.new("6/5/27", locale: :en, reference_datetime: ~U[1950-01-01 09:00:00Z]).lines
    assert line.formatted == "June 5, 1927"
  end

  defp phrases(locale) do
    for rule <- Grammar.rules(),
        slots <- Grammar.cells(rule),
        phrases = Grammar.phrases(rule, slots, locale),
        is_list(phrases),
        phrase <- Enum.take(phrases, 1) do
      phrase
    end
  end

  defp asks_the_clock(phrases, locale) do
    Enum.filter(phrases, fn phrase ->
      clocks =
        read_clocks(fn -> Sheet.new(phrase, locale: locale, reference_datetime: @now) end)

      match?([_ | _], clocks)
    end)
  end

  defp read_clocks(fun) do
    test = self()

    reader =
      spawn_link(fn ->
        receive do
          :go -> fun.()
        end

        send(test, :read)
      end)

    :erlang.trace(reader, true, [:call])
    send(reader, :go)
    assert_receive :read, 30_000
    delivered = :erlang.trace_delivered(reader)
    assert_receive {:trace_delivered, _reader, ^delivered}, 30_000
    traced([])
  end

  defp traced(calls) do
    receive do
      {:trace, _reader, :call, call} -> traced([call | calls])
    after
      0 -> calls
    end
  end
end
