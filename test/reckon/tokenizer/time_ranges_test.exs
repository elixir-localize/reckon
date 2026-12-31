defmodule Reckon.Tokenizer.TimeRangesTest do
  use ExUnit.Case, async: true

  # The hours between two times are one amount in a sum.
  for {locale, line, answer} <- [
        {:en, "9:00-12:30 + 13:00-17:00", "7.5 hours"},
        {:en, "9:00 - 12:30 + 13:00 - 17:00", "7.5 hours"},
        {:en, "9am-12:30pm + 1pm-5pm", "7.5 hours"},
        {:en, "9:00-12:30 - 9am to 5pm", "-4.5 hours"},
        {:en, "9am to 5pm - 9:00-12:30", "4.5 hours"},
        {:en, "2 hours + 9:00-12:30", "5.5 hours"},
        {:de, "von 9 bis 12 Uhr + von 13 bis 17 Uhr", "7 Stunden"},
        {:fr, "de 9h à 12h + de 13h à 17h", "7\u00A0heures"},
        {:es, "de las 9:00 a las 12:00 + de las 13:00 a las 17:00", "7 horas"},
        {:it, "dalle 9 alle 12 + dalle 13 alle 17", "7 ore"},
        {:ja, "9時から12時 + 13時から17時", "7 時間"}
      ] do
    test "`#{line}`" do
      assert Reckon.calculate(unquote(line), locale: unquote(locale)) == {:ok, unquote(answer)}
    end
  end

  test "a length after a range moves its end" do
    assert Reckon.parse("9am to 5pm - 30 min", locale: :en) ==
             {:ok,
              {:span, {:time, 9, 0, 0}, {:sub, {:time, 17, 0, 0}, {:quantity, 30, "minute"}}}}
  end
end
