defmodule Reckon.Temporal.ZoneQuestionTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "how far apart two clocks are, whichever is ahead" do
    assert_answers([
      {:en, "time difference between London and Tokyo", "9 hours"},
      {:en, "time difference between Tokyo and London", "9 hours"},
      {:de, "Zeitunterschied zwischen London und Tokio", "9 Stunden"},
      {:fr, "décalage horaire entre Londres et Tokyo", "9 heures"},
      {:es, "diferencia horaria entre Londres y Tokio", "9 horas"},
      {:ja, "ロンドンと東京の時差", "9 時間"}
    ])
  end

  test "one time in two places" do
    assert_answers([
      {:en, "9am tomorrow in Tokyo to London", "Dec 28, 2026, 12:00 AM"},
      {:en, "what time is it in Tokyo when it is 9am in London", "6:00 PM"}
    ])
  end

  test "one place has no difference" do
    assert_answers([
      {:en, "time difference between London", :refused}
    ])
  end
end
