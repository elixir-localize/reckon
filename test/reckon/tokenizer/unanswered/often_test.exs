defmodule Reckon.Tokenizer.Unanswered.OftenTest do
  use ExUnit.Case, async: true

  @refused [
    en: "monthly on Friday",
    en: "every month on Friday",
    en: "every year on Friday",
    en: "weekly on the last Friday",
    de: "monatlich am Freitag",
    ja: "毎年金曜日"
  ]

  # A day that says `every` is the rule, and what goes before it a remark.
  @weekly ["every Friday of every month", "monthly meeting every Friday", "weekly on Friday"]

  for {language, line} <- @refused do
    test "`#{line}` does not say which day is meant" do
      assert {:error, _reason} = Reckon.parse(unquote(line), locale: unquote(language))
    end
  end

  for line <- @weekly do
    test "`#{line}` is every Friday" do
      assert {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 5]], []}} =
               Reckon.parse(unquote(line), locale: :en)
    end
  end

  for {line, every} <- [{"monthly", {1, "month"}}, {"quarterly", {3, "month"}}] do
    test "`#{line} on the last Friday` is the last of a month" do
      assert {:ok, {:repeat, unquote(Macro.escape(every)), [weekdays: [{-1, 5}]], []}} =
               Reckon.parse("#{unquote(line)} on the last Friday", locale: :en)
    end
  end
end
