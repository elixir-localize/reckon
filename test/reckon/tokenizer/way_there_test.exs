defmodule Reckon.Tokenizer.WayThereTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a length to a place is a length" do
    assert_answers([
      {:en, "flight of 9 hours to Tokyo", "9 hours"},
      {:en, "trip of 3 hours to Tokyo", "3 hours"},
      {:de, "3 Stunden nach Berlin", "3 Stunden"},
      {:fr, "trajet de 3h à Tokyo", "3 heures"},
      {:es, "viaje de 3 horas a Madrid", "3 horas"},
      {:ja, "東京へのフライト9時間", "9 時間"}
    ])
  end

  test "an hour that is a time stays one" do
    assert_answers([
      {:fr, "réunion de 9h à Tokyo", "09:00"},
      {:en, "9am in Tokyo", "9:00 AM"},
      {:fr, "il y a 2 heures à Tokyo", "27 déc. 2026, 19:00"},
      {:es, "dentro de 2 horas en Tokio", "27 dic 2026, 23:00"}
    ])
  end
end
