defmodule Reckon.Tokenizer.BareHoursTest do
  use ExUnit.Case, async: true

  @nine_to_five [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]

  test "two numbers after a day that is repeated are hours" do
    for line <- ["every Monday 9 to 17", "Mondays from 9 to 5", "every Monday between 9 and 5"] do
      assert {line, parse(line)} ==
               {line, {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1]], @nine_to_five}}}
    end

    assert parse("daily 9 to 5") == {:ok, {:repeat, {1, "day"}, [], @nine_to_five}}
  end

  test "and so are those after one day" do
    assert parse("Friday 9 to 5") ==
             {:ok, {:span, {:at, {:weekday, :coming, 5}, {:time, 9, 0, 0}}, {:time, 17, 0, 0}}}
  end

  test "a night ends in the morning" do
    assert {:ok, {:repeat, _, _, [during: {{:time, 22, 0, 0}, {:time, 6, 0, 0}}]}} =
             parse("every Monday 22 to 6")
  end

  test "days of a month, and numbers with no day, are no hours" do
    assert {:ok, {:span, {:named_day, 1, _}, {:date, :nearest, 6, 17}}} =
             parse("Monday 9 to 17 June")

    assert {:ok, {:repeat, {1, "month"}, [days: [5, 6, 7, 8, 9, 10]], []}} =
             Reckon.parse("cada mes de 5 a 10", locale: :es)

    for line <- ["9 to 5", "Monday 9 to 17 people", "every month from 5 to 10"] do
      assert {^line, {:error, _reason}} = {line, parse(line)}
    end
  end

  defp parse(line) do
    Reckon.parse(line, locale: :en)
  end
end
